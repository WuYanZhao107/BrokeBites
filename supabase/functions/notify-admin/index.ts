/**
 * notify-admin：有新的推荐 / 纠错 / 反馈 / 点评 / 菜品补充时，发邮件通知管理员。
 *
 * 由数据库触发器（migrations/0003_notify_admin.sql）通过 pg_net 调用，
 * 不对外公开：请求头必须带上和 NOTIFY_SECRET 一致的 x-notify-secret。
 *
 * 需要设置的密钥（supabase secrets set ...）：
 *   RESEND_API_KEY  resend.com 后台生成的 API Key
 *   ADMIN_EMAIL     收通知的邮箱（免费版只能发到注册 Resend 用的那个邮箱）
 *   NOTIFY_SECRET   一串随机字符，和数据库 Vault 里的 notify_admin_secret 一致
 *
 * 部署：supabase functions deploy notify-admin --no-verify-jwt
 */

const RESEND_ENDPOINT = "https://api.resend.com/emails";
const FROM_ADDRESS = "BrokeBites <onboarding@resend.dev>";

const TABLES = ["restaurant_submissions", "reports", "feedback", "reviews", "menu_item_submissions"] as const;
type TableName = (typeof TABLES)[number];

interface NotifyPayload {
  table: TableName;
  record: Record<string, unknown>;
}

interface Email {
  subject: string;
  rows: Array<[label: string, value: unknown]>;
  replyTo?: string;
}

const CUISINE_LABELS: Record<string, string> = {
  chinese: "中餐",
  japanese: "日料",
  korean: "韩餐",
  southeast_asian: "东南亚",
  south_asian: "印度/南亚",
  middle_eastern: "中东",
  western: "汉堡/西餐",
  italian: "披萨/意餐",
  cafe: "咖啡/早午餐",
  dessert: "甜品/饮品",
  other: "其他",
};

const REPORT_LABELS: Record<string, string> = {
  price: "价格变了",
  hours: "营业时间不对",
  deal: "折扣失效",
  closed: "店关门了",
  other: "其他",
};

const FEEDBACK_LABELS: Record<string, string> = {
  idea: "功能建议",
  bug: "遇到问题",
  data: "数据不准",
  other: "其他",
};

function text(value: unknown): string {
  if (value === null || value === undefined || value === "") return "—";
  return typeof value === "string" ? value : JSON.stringify(value);
}

function escapeHtml(value: string): string {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

/** 只接受看起来像邮箱的 contact 作为回复地址，直接点"回复"就能联系用户。 */
function replyAddress(contact: unknown): string | undefined {
  return typeof contact === "string" && /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(contact) ? contact : undefined;
}

function buildEmail({ table, record }: NotifyPayload): Email {
  switch (table) {
    case "restaurant_submissions":
      return {
        subject: `【BrokeBites】新店推荐：${text(record.name)}`,
        replyTo: replyAddress(record.contact),
        rows: [
          ["店名", record.name],
          ["人均", `$${text(record.price_per_person)}`],
          ["菜系", CUISINE_LABELS[String(record.cuisine)] ?? record.cuisine],
          ["区域", record.area],
          ["地址", record.address],
          ["坐标", record.lat ? `${record.lat}, ${record.lng}` : "没带（审核时需要补）"],
          ["营业时间", record.opening_hours_text],
          ["折扣", record.deal],
          ["学生优惠", record.student_deal],
          ["备注", record.notes],
          ["联系方式", record.contact],
          ["审核命令", `select public.approve_submission('${text(record.id)}');`],
        ],
      };
    case "reports":
      return {
        subject: `【BrokeBites】店铺纠错：${REPORT_LABELS[String(record.kind)] ?? record.kind}`,
        replyTo: replyAddress(record.contact),
        rows: [
          ["类型", REPORT_LABELS[String(record.kind)] ?? record.kind],
          ["店铺 ID", record.restaurant_id],
          ["内容", record.message],
          ["联系方式", record.contact],
        ],
      };
    case "feedback":
      return {
        subject: `【BrokeBites】意见反馈：${FEEDBACK_LABELS[String(record.kind)] ?? record.kind}`,
        replyTo: replyAddress(record.contact),
        rows: [
          ["类型", FEEDBACK_LABELS[String(record.kind)] ?? record.kind],
          ["内容", record.message],
          ["联系方式", record.contact],
          ["环境", record.context],
        ],
      };
    case "reviews": {
      const photos = Array.isArray(record.photo_paths) ? record.photo_paths.length : 0;
      return {
        subject: `【BrokeBites】新点评 ${"★".repeat(Number(record.rating) || 0)}`,
        rows: [
          ["评分", `${text(record.rating)} / 5`],
          ["店铺 ID", record.restaurant_id],
          ["昵称", record.nickname],
          ["内容", record.comment],
          ["照片", photos > 0 ? `${photos} 张` : "无"],
          ["隐藏命令", `update public.reviews set hidden = true where id = '${text(record.id)}';`],
        ],
      };
    }
    case "menu_item_submissions":
      return {
        subject: `【BrokeBites】菜品补充：${text(record.name)}`,
        replyTo: replyAddress(record.contact),
        rows: [
          ["菜名", record.name],
          ["价格", `$${text(record.price)}`],
          ["店铺 ID", record.restaurant_id],
          ["备注", record.note],
          ["联系方式", record.contact],
          ["审核命令", `select public.approve_menu_item('${text(record.id)}');`],
        ],
      };
  }
}

function renderHtml(email: Email): string {
  const rows = email.rows
    .map(
      ([label, value]) =>
        `<tr><td style="padding:6px 12px 6px 0;color:#57534E;white-space:nowrap;vertical-align:top">${escapeHtml(label)}</td>` +
        `<td style="padding:6px 0;color:#1C1917;white-space:pre-wrap">${escapeHtml(text(value))}</td></tr>`,
    )
    .join("");
  return `<div style="font-family:Arial,sans-serif;font-size:14px;line-height:1.6">
<h2 style="color:#C2410C;margin:0 0 12px">${escapeHtml(email.subject)}</h2>
<table style="border-collapse:collapse">${rows}</table>
<p style="color:#57534E;margin-top:16px">在 Supabase 控制台 → Table Editor → admin_inbox 查看全部待处理项。</p>
</div>`;
}

/** 常量时间比较，避免通过响应时间猜出密钥。 */
function safeEqual(a: string, b: string): boolean {
  const left = new TextEncoder().encode(a);
  const right = new TextEncoder().encode(b);
  if (left.length !== right.length) return false;
  let diff = 0;
  for (let i = 0; i < left.length; i++) diff |= left[i] ^ right[i];
  return diff === 0;
}

function isPayload(value: unknown): value is NotifyPayload {
  if (typeof value !== "object" || value === null) return false;
  const candidate = value as Partial<NotifyPayload>;
  return (
    TABLES.includes(candidate.table as TableName) &&
    typeof candidate.record === "object" &&
    candidate.record !== null
  );
}

Deno.serve(async (request: Request): Promise<Response> => {
  if (request.method !== "POST") return new Response("Method not allowed", { status: 405 });

  const secret = Deno.env.get("NOTIFY_SECRET");
  const apiKey = Deno.env.get("RESEND_API_KEY");
  const adminEmail = Deno.env.get("ADMIN_EMAIL");
  if (!secret || !apiKey || !adminEmail) {
    return new Response("Notification is not configured", { status: 503 });
  }

  if (!safeEqual(request.headers.get("x-notify-secret") ?? "", secret)) {
    return new Response("Unauthorized", { status: 401 });
  }

  let payload: unknown;
  try {
    payload = await request.json();
  } catch {
    return new Response("Invalid JSON", { status: 400 });
  }
  if (!isPayload(payload)) return new Response("Unsupported payload", { status: 400 });

  const email = buildEmail(payload);
  const response = await fetch(RESEND_ENDPOINT, {
    method: "POST",
    headers: { Authorization: `Bearer ${apiKey}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      from: FROM_ADDRESS,
      to: [adminEmail],
      subject: email.subject,
      html: renderHtml(email),
      ...(email.replyTo ? { reply_to: email.replyTo } : {}),
    }),
  });

  if (!response.ok) {
    console.error("Resend failed", response.status, await response.text());
    return new Response("Email delivery failed", { status: 502 });
  }
  return new Response("ok");
});
