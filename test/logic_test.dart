import 'package:brokebites/models/opening_hours.dart';
import 'package:brokebites/models/restaurant.dart';
import 'package:brokebites/utils/format.dart';
import 'package:brokebites/utils/geo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('OpeningHours', () {
    // 2026-11-30 是周一
    DateTime monday(int hour, int minute) =>
        DateTime(2026, 11, 30, hour, minute);

    final hours = OpeningHours.fromJson(const {
      'mon': [
        ['11:00', '14:30'],
        ['17:00', '21:00'],
      ],
      'sun': [
        ['18:00', '02:00'],
      ],
    });

    test('营业时段内为营业中', () {
      final status = hours.statusAt(monday(12, 0));
      expect(status.state, OpenState.open);
      expect(status.minutesLeft, 150);
    });

    test('距打烊 45 分钟内为即将打烊', () {
      expect(hours.statusAt(monday(20, 30)).state, OpenState.closingSoon);
    });

    test('午休时显示下一段开门时间', () {
      final status = hours.statusAt(monday(15, 0));
      expect(status.state, OpenState.closed);
      expect(status.label, '17:00 开门');
    });

    test('前一天营业到凌晨的时段在今天凌晨仍算营业', () {
      expect(hours.statusAt(monday(1, 0)).isOpen, isTrue);
      expect(hours.statusAt(monday(3, 0)).isOpen, isFalse);
    });

    test('当天没有时段为今日已打烊', () {
      final tuesday = DateTime(2026, 12, 1, 12, 0);
      expect(hours.statusAt(tuesday).label, '今日已打烊');
    });

    test('格式错误的时间被忽略', () {
      final broken = OpeningHours.fromJson(const {
        'mon': [
          ['25:99', '21:00'],
          ['11:00'],
        ],
      });
      expect(broken.days[DateTime.monday], isEmpty);
    });
  });

  group('Restaurant.fromJson', () {
    test('解析 Supabase 返回的数据，空字符串视为 null', () {
      final r = Restaurant.fromJson(const {
        'id': 'a1',
        'name': ' 测试店 ',
        'price_per_person': '12.50',
        'cuisine': 'japanese',
        'area': 'Carlton',
        'lat': -37.8,
        'lng': 144.96,
        'deal': '',
        'student_deal': '学生 9 折',
        'free_tram_zone': true,
        'verified_at': '2026-11-20',
      });
      expect(r.name, '测试店');
      expect(r.pricePerPerson, 12.5);
      expect(r.cuisine, Cuisine.japanese);
      expect(r.area, Area.carlton);
      expect(r.hasDeal, isFalse);
      expect(r.hasStudentDeal, isTrue);
      expect(r.freeTramZone, isTrue);
      expect(r.verifiedAt, DateTime(2026, 11, 20));
    });

    test('未知菜系归为其他', () {
      expect(Cuisine.fromCode('martian'), Cuisine.other);
    });
  });

  group('格式化与距离', () {
    test('价格', () {
      expect(formatPriceShort(12), '\$12');
      expect(formatPriceShort(12.5), '\$12.5');
      expect(formatPriceShort(12.95), '\$12.95');
      expect(formatPriceFull(9.5), '\$9.50');
    });

    test('距离', () {
      expect(formatDistance(347), '350 m');
      expect(formatDistance(1260), '1.3 km');
    });

    test('Melbourne Central 到墨大约 1.2 公里', () {
      const melbourneCentral = LatLng(-37.8102, 144.9628);
      const uniMelb = LatLng(-37.7983, 144.9610);
      final meters = distanceMeters(melbourneCentral, uniMelb);
      expect(meters, inInclusiveRange(1200, 1450));
      expect(walkingMinutes(meters), inInclusiveRange(15, 19));
    });
  });
}
