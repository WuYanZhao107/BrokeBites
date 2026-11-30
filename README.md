# BrokeBites · 墨尔本穷鬼地图

墨尔本 CBD + Carlton 便宜吃饭地图：看附近哪家便宜、哪家打折，附带实时公交到站。
目前是网页版（PWA），一套 Flutter 代码，以后可以直接打包 iOS / Android。

## 功能

- 地图 + 列表（OSM 底图，暗色模式自动调暗）：价格气泡标记，有折扣的店用橙色高亮；点标记或列表项打开详情
- 搜索（店名 / 菜系 / 折扣 / 地址）与筛选：人均、菜系（多选）、区域、有折扣、学生价、营业中、收藏
- 排序：离我最近 / 人均最低；列表分页，滚到底自动加载
- 营业状态：营业中 / 即将打烊 / 几点开门，每分钟自动刷新
- 实时公交：附近 600 米内的火车、电车、巴士站和接下来几班车（PTV API，30 秒刷新）
- 收藏：存在浏览器本地，不需要注册
- 用户推荐新店：菜系、区域、营业时间全部下拉 / 点选，人均只能输数字；提交后待你审核
- 意见反馈 + 店铺纠错：都进入你的管理员收件箱
- 菜单：你在 Excel「菜单」页录入，用户也能补充菜品（你审核后上线）
- 点评：1–5 星 + 文字 + 最多 3 张实拍照片，直接显示；列表可按"好评"排序
- 亮色 / 暗色 / 跟随系统，三档响应式布局（手机 375、平板 768、桌面 1280+）

## 本地运行

```powershell
flutter pub get
flutter run -d chrome
```

没有配置 Supabase 时自动使用内置示例数据（店名以"示例·"开头），可以先看界面效果。

## 连接 Supabase（真实数据）

1. 在 [supabase.com](https://supabase.com) 新建项目，区域选 **Melourne**
2. 控制台 → SQL Editor，粘贴 `supabase/migrations/0001_init.sql` 全部内容并运行
3. 控制台 → Project Settings → API，复制 Project URL 和 publishable key（旧项目叫 anon key）
4. 复制 `env.example.json` 为 `env.json`，填入上面两项（`env.json` 不会提交到 git）
5. 运行：

```powershell
flutter run -d chrome --dart-define-from-file=env.json
```

店铺数据：在"BrokeBites 录店表"里录完后，可以让 Claude 直接从表格生成导入 SQL。

## 管理用户提交（推荐新店 / 纠错 / 反馈）

先在 SQL Editor 里运行 `supabase/migrations/0002_submissions_feedback.sql`；
收录范围扩大到全墨尔本后，再运行一次 `0005_all_melbourne.sql`（区域可以是任意 suburb）。

用户推荐时输入店名会自动搜索（OpenStreetMap 的 Photon 服务），选中结果后地址、坐标、区域都自动带上，
邮件里的审核命令直接运行即可；搜不到时用户会手动填，这种推荐审核时需要补坐标。
连锁店重名时，审核会自动把名字改成 "店名 · 区域"。

- **看收件箱**：控制台 → Table Editor → `admin_inbox`，所有提交按时间倒序，`needs_action = true` 的是待处理
- **通过一家推荐**（SQL Editor）：

  ```sql
  -- 推荐里带了坐标
  select public.approve_submission('推荐的 id');
  -- 没带坐标：在 Google Maps 上右键店铺复制坐标，补进来
  select public.approve_submission('推荐的 id', -37.8105, 144.9649);
  ```

- **拒绝**：

  ```sql
  update public.restaurant_submissions
  set status = 'rejected', reviewed_at = now(), review_note = '重复了'
  where id = '推荐的 id';
  ```

- **标记反馈已处理**：在 `feedback` / `reports` 表里把 `resolved` 改成 `true`

前端只有提交权限，读不到任何人提交的内容（里面可能有邮箱）。

### 点评和菜单

先运行 `supabase/migrations/0004_reviews_menu.sql`（会自动建好存放点评照片的 Storage 桶）。

- **隐藏一条点评**（垃圾内容、广告等）：

  ```sql
  update public.reviews set hidden = true where id = '点评 id';
  ```

- **通过用户补充的菜品**：`select public.approve_menu_item('补充的 id');`
- **录菜单**：在 `data/restaurants.xlsx` 的「菜单」页录，然后重新生成并运行 `supabase/seed/restaurants.sql`

点评、菜品补充也会出现在 `admin_inbox`，配了邮件通知的话会收到邮件（附带隐藏 / 审核命令）。

### 新提交自动发邮件通知（可选）

用 [Resend](https://resend.com) 发信，免费版每天 100 封、每月 3000 封；不验证域名时只能发到注册 Resend 用的邮箱，正好用来通知自己。

1. 注册 Resend，后台 API Keys 生成一个 key
2. 想一串随机字符当通知密钥（比如在 PowerShell 运行 `[guid]::NewGuid()`）
3. 部署邮件函数：

   ```powershell
   supabase secrets set RESEND_API_KEY=你的ResendKey ADMIN_EMAIL=你注册Resend的邮箱 NOTIFY_SECRET=上面那串随机字符
   supabase functions deploy notify-admin --no-verify-jwt
   ```

4. SQL Editor 里存两个密钥（只做一次），然后运行 `supabase/migrations/0003_notify_admin.sql`：

   ```sql
   select vault.create_secret('https://你的项目ID.supabase.co/functions/v1/notify-admin', 'notify_admin_url');
   select vault.create_secret('上面那串随机字符', 'notify_admin_secret');
   ```

之后每来一条推荐 / 纠错 / 反馈都会收到邮件，新店推荐的邮件里直接附带审核命令；用户留了邮箱的话，直接点"回复"就能联系他。
通知失败不会影响用户提交。

## 接入实时公交（PTV）

拿到 PTV 发来的 Developer ID 和 API Key 后：

```powershell
npm install -g supabase
supabase login
supabase link --project-ref 你的项目ID
supabase secrets set PTV_DEV_ID=你的DevID PTV_API_KEY=你的Key
supabase functions deploy ptv-departures --no-verify-jwt
```

前端不需要改，刷新页面后"附近公交"就会显示实时到站。

## 部署上线（Cloudflare Pages，免费、不限流量）

### 方式一：GitHub 自动部署（推荐，本机不用装 Node.js）

每次 `git push` 到 `main`，GitHub Actions 会自动检查代码、打包并发布到 `https://brokebites.pages.dev`（流程见 `.github/workflows/deploy.yml`）。

第一次需要在 GitHub 仓库 → Settings → Secrets and variables → Actions → **New repository secret** 添加 4 个：

| 名字 | 值 |
|---|---|
| `SUPABASE_URL` | 和 `env.json` 里的一样 |
| `SUPABASE_ANON_KEY` | 和 `env.json` 里的一样（publishable key） |
| `CLOUDFLARE_API_TOKEN` | Cloudflare → My Profile → API Tokens → Create Token → 自定义，权限选 Account · Cloudflare Pages · Edit |
| `CLOUDFLARE_ACCOUNT_ID` | Cloudflare 控制台首页右侧 / Workers & Pages 页右侧的 Account ID |

换地图服务时，在同一页的 **Variables** 标签添加 `MAP_TILE_URL` 等（名字同 `env.example.json`），不填就用默认 OSM。

### 方式二：本机一键脚本

需要先安装 [Node.js LTS](https://nodejs.org)（或 `winget install OpenJS.NodeJS.LTS`，装完重开 PowerShell），然后在项目目录运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\deploy.ps1
```

脚本会依次：检查代码 → 打包网页 → 发布到 Cloudflare。第一次会打开浏览器让你登录 Cloudflare，并自动创建项目（名字被占用时加参数 `-ProjectName 别的名字`）。

`web/_headers` 设置了入口文件不缓存，发布新版本后用户刷新即可看到。

## 换地图服务

地图瓦片地址在 `env.json` 里配置，改完重新部署即可，不用改代码：

| 配置项 | 说明 |
|---|---|
| `MAP_TILE_URL` | 瓦片地址，支持 `{z}` `{x}` `{y}`，高清屏用 `{r}` |
| `MAP_TILE_URL_DARK` | 暗色模式专用地址（选填，不填就给普通地图加滤镜） |
| `MAP_ATTRIBUTION` / `MAP_ATTRIBUTION_URL` | 地图右下角的版权署名，按地图服务要求填写 |
| `MAP_MAX_NATIVE_ZOOM` | 该服务支持的最大缩放级别 |

默认是 OSM 官方瓦片，只适合小流量测试；正式推广前换成 Stadia Maps、MapTiler 等付费服务。

## 检查代码

```powershell
flutter analyze
flutter test
```

## 录店表

`data/restaurants.xlsx`：菜系、区域等列带下拉，人均和经纬度有范围校验。

在 Supabase 里改过数据、或者网站推荐上线了新店之后，先把数据库同步回表格，再在表格里改，避免导入时被旧数据覆盖：

```powershell
python tools/sync_from_supabase.py            # 预览会改什么
python tools/sync_from_supabase.py --write    # 写入表格（自动备份原文件）
python tools/convert_restaurants.py data/restaurants.xlsx supabase/seed/restaurants.sql
```

## 目录结构

```
lib/
  main.dart / app.dart     入口、主题模式、全局状态注入
  config.dart              运行时配置（--dart-define）
  theme/                   设计 tokens、亮/暗主题、业务语义色
  models/                  店铺、营业时间、公交、反馈
  data/                    Supabase REST、PTV 代理、定位、本地存储、示例数据
  state/                   AppState（筛选 / 排序 / 分页 / 收藏 / 定位）
  widgets/                 卡片、地图、筛选栏、详情、公交面板、反馈表单
  screens/home_screen.dart 三档响应式布局
supabase/
  migrations/0001_init.sql 建表 + 行级权限
  migrations/0002_...sql   推荐新店、意见反馈、管理员收件箱、一键审核
  migrations/0003_...sql   新提交时触发邮件通知
  migrations/0004_...sql   菜单、菜品补充、点评、点评照片存储桶
  functions/notify-admin   通过 Resend 发通知邮件（TypeScript / Deno）
  functions/ptv-departures PTV 签名代理（TypeScript / Deno）
```

## 数据来源与署名

- 底图：© OpenStreetMap contributors（OSM 官方瓦片，用户量上来后换 MapTiler 等服务）
- 公交：PTV Timetable API（CC BY 4.0）。本应用不是 PTV 官方应用
