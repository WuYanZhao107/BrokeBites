import 'package:latlong2/latlong.dart';

import '../models/opening_hours.dart';
import '../models/restaurant.dart';

/// 内置示例数据：还没连接 Supabase 时用来演示界面。
///
/// 店名、价格、折扣都是虚构的（名字以"示例·"开头），坐标只是落在对应街道附近。
/// 真实数据请录入"BrokeBites 录店表"，再导入 Supabase。
final List<Restaurant> demoRestaurants = [
  Restaurant(
    id: 'demo-01',
    name: '示例·深夜拉面屋',
    pricePerPerson: 11.9,
    cuisine: Cuisine.japanese,
    area: Areas.cbd,
    location: const LatLng(-37.8105, 144.9649),
    deal: '平日午市拉面 + 饮料 \$11.9',
    dealHours: '周一至周五 11:30–14:30',
    studentDeal: '出示学生卡免费加面',
    openingHoursText: '每天 11:00–23:30',
    openingHours: _daily('11:00', '23:30'),
    address: '示例地址 · Swanston St',
    freeTramZone: true,
    notes: '晚上 7 点左右要排队',
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-02',
    name: '示例·川味小馆',
    pricePerPerson: 13.5,
    cuisine: Cuisine.chinese,
    area: Areas.cbd,
    location: const LatLng(-37.8117, 144.9681),
    studentDeal: '学生卡 9 折',
    openingHoursText: '每天 11:30–22:00',
    openingHours: _daily('11:30', '22:00'),
    address: '示例地址 · Little Bourke St',
    freeTramZone: true,
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-03',
    name: '示例·Pho 一碗',
    pricePerPerson: 12,
    cuisine: Cuisine.southeastAsian,
    area: Areas.cbd,
    location: const LatLng(-37.8128, 144.9612),
    deal: '周二大碗 Pho \$10',
    dealHours: '每周二全天',
    openingHoursText: '每天 10:00–21:00',
    openingHours: _daily('10:00', '21:00'),
    address: '示例地址 · Elizabeth St',
    freeTramZone: true,
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-04',
    name: '示例·Lygon 披萨角',
    pricePerPerson: 9.5,
    cuisine: Cuisine.italian,
    area: Areas.carlton,
    location: const LatLng(-37.7985, 144.9668),
    deal: '午市两块切片披萨 \$9.5',
    dealHours: '每天 11:00–15:00',
    openingHoursText: '周日至周四 11:00–22:00，周五周六到 00:30',
    openingHours: OpeningHours.fromJson(const {
      'mon': [
        ['11:00', '22:00'],
      ],
      'tue': [
        ['11:00', '22:00'],
      ],
      'wed': [
        ['11:00', '22:00'],
      ],
      'thu': [
        ['11:00', '22:00'],
      ],
      'fri': [
        ['11:00', '00:30'],
      ],
      'sat': [
        ['11:00', '00:30'],
      ],
      'sun': [
        ['11:00', '22:00'],
      ],
    }),
    address: '示例地址 · Lygon St',
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-05',
    name: '示例·韩式便当',
    pricePerPerson: 14,
    cuisine: Cuisine.korean,
    area: Areas.cbd,
    location: const LatLng(-37.8098, 144.9690),
    studentDeal: '学生套餐 \$12',
    openingHoursText: '周一至周六 11:00–20:30，周日休息',
    openingHours: _weekdays(
      '11:00',
      '20:30',
      days: const ['mon', 'tue', 'wed', 'thu', 'fri', 'sat'],
    ),
    address: '示例地址 · Russell St',
    freeTramZone: true,
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-06',
    name: '示例·墨大门口咖啡',
    pricePerPerson: 8.5,
    cuisine: Cuisine.cafe,
    area: Areas.carlton,
    location: const LatLng(-37.7999, 144.9622),
    deal: '早上 9 点前咖啡 \$4',
    dealHours: '周一至周五 7:00–9:00',
    studentDeal: '学生卡咖啡 \$4.5',
    openingHoursText: '周一至周五 7:00–16:00，周六 8:00–14:00',
    openingHours: OpeningHours.fromJson(const {
      'mon': [
        ['07:00', '16:00'],
      ],
      'tue': [
        ['07:00', '16:00'],
      ],
      'wed': [
        ['07:00', '16:00'],
      ],
      'thu': [
        ['07:00', '16:00'],
      ],
      'fri': [
        ['07:00', '16:00'],
      ],
      'sat': [
        ['08:00', '14:00'],
      ],
    }),
    address: '示例地址 · Grattan St',
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-07',
    name: '示例·市场中东卷饼',
    pricePerPerson: 10,
    cuisine: Cuisine.middleEastern,
    area: Areas.cbd,
    location: const LatLng(-37.8072, 144.9572),
    openingHoursText: '周二、周四至周日 7:00–15:00',
    openingHours: _weekdays(
      '07:00',
      '15:00',
      days: const ['tue', 'thu', 'fri', 'sat', 'sun'],
    ),
    address: '示例地址 · Queen Victoria Market 附近',
    freeTramZone: true,
    notes: '跟着市场开门时间走',
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-08',
    name: '示例·咖喱饭小站',
    pricePerPerson: 11,
    cuisine: Cuisine.southAsian,
    area: Areas.cbd,
    location: const LatLng(-37.8163, 144.9658),
    deal: '咖喱饭 + 烤饼 \$11',
    dealHours: '每天',
    openingHoursText: '每天 11:00–21:30',
    openingHours: _daily('11:00', '21:30'),
    address: '示例地址 · Flinders Ln',
    freeTramZone: true,
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-09',
    name: '示例·周三汉堡',
    pricePerPerson: 15,
    cuisine: Cuisine.western,
    area: Areas.cbd,
    location: const LatLng(-37.8136, 144.9640),
    deal: '周三汉堡买一送一',
    dealHours: '每周三 17:00 以后',
    openingHoursText: '每天 11:00–22:00',
    openingHours: _daily('11:00', '22:00'),
    address: '示例地址 · Bourke St',
    freeTramZone: true,
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-10',
    name: '示例·Carlton 饺子馆',
    pricePerPerson: 12.5,
    cuisine: Cuisine.chinese,
    area: Areas.carlton,
    location: const LatLng(-37.7983, 144.9672),
    studentDeal: '学生卡送一份小菜',
    openingHoursText: '周二至周日 11:30–21:00，周一休息',
    openingHours: _weekdays(
      '11:30',
      '21:00',
      days: const ['tue', 'wed', 'thu', 'fri', 'sat', 'sun'],
    ),
    address: '示例地址 · Faraday St',
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-11',
    name: '示例·奶茶研究所',
    pricePerPerson: 7.5,
    cuisine: Cuisine.dessert,
    area: Areas.cbd,
    location: const LatLng(-37.8095, 144.9652),
    deal: '第二杯半价',
    dealHours: '每天 14:00–17:00',
    openingHoursText: '每天 11:00–23:00',
    openingHours: _daily('11:00', '23:00'),
    address: '示例地址 · Swanston St',
    freeTramZone: true,
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-12',
    name: '示例·Elgin 越南面包',
    pricePerPerson: 8,
    cuisine: Cuisine.southeastAsian,
    area: Areas.carlton,
    location: const LatLng(-37.7955, 144.9668),
    openingHoursText: '周一至周六 8:00–17:00',
    openingHours: _weekdays(
      '08:00',
      '17:00',
      days: const ['mon', 'tue', 'wed', 'thu', 'fri', 'sat'],
    ),
    address: '示例地址 · Elgin St',
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-13',
    name: '示例·学生快餐',
    pricePerPerson: 10.5,
    cuisine: Cuisine.chinese,
    area: Areas.carlton,
    location: const LatLng(-37.8010, 144.9640),
    studentDeal: '学生价 \$9',
    openingHoursText: '周一至周五 10:30–20:00',
    openingHours: _weekdays(
      '10:30',
      '20:00',
      days: const ['mon', 'tue', 'wed', 'thu', 'fri'],
    ),
    address: '示例地址 · Swanston St, Carlton',
    isDemo: true,
  ),
  Restaurant(
    id: 'demo-14',
    name: '示例·Degraves 早午餐',
    pricePerPerson: 16,
    cuisine: Cuisine.cafe,
    area: Areas.cbd,
    location: const LatLng(-37.8168, 144.9652),
    openingHoursText: '每天 7:00–16:00',
    openingHours: _daily('07:00', '16:00'),
    address: '示例地址 · Degraves St',
    freeTramZone: true,
    isDemo: true,
  ),
];

OpeningHours _daily(String open, String close) =>
    _weekdays(open, close, days: OpeningHours.dayKeys);

OpeningHours _weekdays(
  String open,
  String close, {
  required List<String> days,
}) {
  return OpeningHours.fromJson({
    for (final day in days)
      day: [
        [open, close],
      ],
  });
}
