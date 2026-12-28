import XCTest
@testable import KoLens

/// Amounts, dates, times and discounts as Japanese and Chinese apps write them.
final class NumberNotationTests: XCTestCase {
    func testJapanese() {
        let amounts = [
            "1,234円": "1,234 yen", "1億2,000万円": "120,000,000 yen", "1億 2,345万 6,789円": "123,456,789 yen",
            "3万5千円": "35,000 yen", "3万5000円": "35,000 yen", "1万200円": "10,200 yen", "1万5円": "10,005 yen",
            "1.5億円": "150,000,000 yen", "-12,000円": "-12,000 yen", "− 3万円": "-30,000 yen", "+500円": "+500 yen",
            "0円": "0 yen", "3 万円": "30,000 yen", "5百円": "500 yen", "1兆5千億円": "1,500,000,000,000 yen",
            "1.2万": "12,000", "10万+": "100,000+", "¥3.5万": "¥35,000",
        ]
        let notOneAmount = [
            "3万五千円", "千円", "一万円", "1億5千円", "12.500円", "12億 5,000円", "会員", "円", "2号線", "最大3万円割引", "1,000円 2,000円",
            "1万2", "1,234", "1万円+", ",234円", "1,234円(税込)", "数万円", "3点", "3人", "¥1,234", "",
        ]
        let numbers: [(text: String, expected: String)] = [
            ("12月28日", "12 month, 28 day"), ("28日", "28 plain"), ("2026年12月28日(月)", "2026 year, 12 month, 28 day"),
            ("令和8年12月28日", "2026 year, 12 month, 28 day"), ("令和元年5月1日", "2019 year, 5 month, 1 day"),
            ("15時30分", "15 hour, 30 minute"), ("午後3時半", "3 hour, 30 minute"), ("3時間", "3 plain"),
            ("1時間30分", "1 plain, 30 plain"), ("15:30", "15 hour, 30 minute"), ("3年間", "3 year"),
            ("3日間", "3 plain"), ("3か月", "3 plain"), ("9〜10時", "9 hour, 10 hour"),
            ("3〜5万円", "30000 plain, 50000 plain"), ("3割引", "30 percent"), ("2〜3割引", "20 percent, 30 percent"),
            ("3分割", "3 plain"), ("三割引", "30 percent"), ("二〜三割引", "20 percent, 30 percent"), ("統一割引", ""),
            ("最大一万円割引", "10000 plain"), ("三千円分", "3000 plain"), ("千円札", "1000 plain"), ("数千円", ""),
            ("10数万円", "100000 plain"), ("何万円", ""), ("二十五円", "25 plain"), ("万が一", ""), ("十分", ""),
            ("1,234ポイント", "1234 plain"), ("100万人", "1000000 plain"), ("5つ星", "5 plain"),
            ("12/28(月)", "12 month, 28 day"), ("3点", "3 plain"), ("100点満点", "100 plain"),
            ("1泊2日", "1 plain, 2 plain"), ("10倍", "10 plain"), ("第3回", "3 plain"),
            ("〒100-0001", "100 plain, 1 plain"), ("1億5千", "? plain"),
        ]
        check(amounts, notOneAmount, numbers, in: .japanese)
    }

    func testSimplifiedChinese() {
        let amounts = [
            "1,234元": "1,234 yuan", "1.2万元": "12,000 yuan", "1亿2,000万元": "120,000,000 yuan",
            "1万2千元": "12,000 yuan", "1万零500元": "10,500 yuan", "1.5万亿元": "1,500,000,000,000 yuan",
            "3千元": "3,000 yuan", "1,234.50元": "1,234.5 yuan", "1.2万+": "12,000+", "10万+": "100,000+",
            "3千+": "3,000+", "10w+": "100,000+", "1.5亿": "150,000,000", "¥12.8万": "¥128,000", "￥1.2万": "¥12,000",
        ]
        let notOneAmount = [
            "1.2w", "65W", "1万2", "1万2元", "3千5", "1.2万人付款", "1万五千元", "100", "¥100", "两万元", ",234元", "8折", "5千米",
            "3点", "12-28", "100兆",
        ]
        let numbers: [(text: String, expected: String)] = [
            ("12月28日", "12 month, 28 day"), ("12月28号", "12 month, 28 day"), ("1号线", "1 plain"),
            ("12-28 15:30", "12 month, 28 day, 15 hour, 30 minute"), ("下午3点半", "3 hour, 30 minute"),
            ("3点钟", "3 hour"), ("3小时", "3 plain"), ("30分钟", "30 plain"), ("4.8分", "4.8 numberOrDate(day: 8)"),
            ("8.5折", "15 percent"), ("88折", "12 percent"), ("7~8折", "30 percent, 20 percent"),
            ("折扣8折起", "20 percent"), ("3折叠", "3 plain"), ("9成新", "90 percent"), ("八成新", "80 percent"),
            ("首付3成", "30 percent"), ("最高7成以上", "70 percent"), ("2~3成", "20 percent, 30 percent"),
            ("3成团", "3 plain"), ("统一成人民币", ""), ("八折", "20 percent"), ("八五折", "15 percent"),
            ("七至八折", "20 percent"), ("七折-八折", "30 percent, 20 percent"), ("统一折扣", ""), ("日利率万分之5", "0.05 percent"),
            ("千分之三", "0.3 percent"), ("百分之二十五", "25 percent"), ("百分之十", "10 percent"), ("3.5‰", "0.35 percent"),
            ("三分之一", ""), ("已售1.2w+", "12000 plain"), ("65W充电", "65 plain"), ("2成人1儿童", "2 plain, 1 plain"),
            ("5千米", "5 plain"), ("3千克", "3 plain"), ("3千块", "3000 plain"), ("3百米", "300 plain"),
            ("3至5天", "3 plain, 5 plain"), ("3到5万元", "30000 plain, 50000 plain"),
            ("3万至5万元", "30000 plain, 50000 plain"), ("100元至200元", "100 plain, 200 plain"), ("几百元", ""),
            ("数万人", ""), ("两万元", "20000 plain"), ("一百二十元", "120 plain"), ("一万五千元", "15000 plain"),
            ("一百零五元", "105 plain"), ("十元", "10 plain"), ("百元店", "100 plain"), ("已售1.2万+", "12000 plain"),
            ("1.2万人付款", "12000 plain"), ("满300减40", "300 plain, 40 plain"), ("24小时", "24 plain"),
            ("7x24小时", "7 plain, 24 plain"), ("100兆宽带", "100 plain"), ("2.5万亿", "2500000000000 plain"),
            ("5个月", "5 plain"), ("第2件半价", "2 plain"), ("10多万元", "100000 plain"), ("30余万人", "300000 plain"),
            ("10几万", "100000 plain"), ("100多元", "100 plain"), ("千元机", "1000 plain"), ("3-5天", "3 plain, 5 plain"),
            ("到2026年", "2026 year"),
            ("2026-12-28 15:30:45", "2026 year, 12 month, 28 day, 15 hour, 30 minute, 45 plain"),
        ]
        check(amounts, notOneAmount, numbers, in: .simplifiedChinese)
    }

    func testTraditionalChinese() {
        let amounts = [
            "1,234元": "1,234 NT$/HK$", "1.2萬元": "12,000 NT$/HK$", "1億2,000萬元": "120,000,000 NT$/HK$",
            "1.2兆元": "1,200,000,000,000 NT$/HK$", "1.2萬+": "12,000+",
        ]
        let notOneAmount = [
            "1萬2", ",234元",
        ]
        let numbers: [(text: String, expected: String)] = [
            ("12月28日(週一)", "12 month, 28 day"), ("下午3點半", "3 hour, 30 minute"), ("100點", "100 plain"),
            ("10點", "10 hour"), ("1.2萬人", "12000 plain"), ("兩萬元", "20000 plain"), ("3萬5千元", "35000 plain"),
            ("1.2兆元", "1200000000000 plain"), ("8折優惠", "20 percent"), ("數萬元", ""), ("3摺疊", "3 plain"),
        ]
        check(amounts, notOneAmount, numbers, in: .traditionalChinese)
    }

    private func check(
        _ amounts: [String: String], _ notOneAmount: [String], _ numbers: [(text: String, expected: String)],
        in language: SourceLanguage
    ) {
        for (text, english) in amounts {
            XCTAssertEqual(FixedTranslation.amount(text, in: language), english, text)
        }
        for text in notOneAmount {
            XCTAssertNil(FixedTranslation.amount(text, in: language), text)
        }
        for item in numbers {
            let found = KoreanNumberParser.amounts(in: NumberNotation.korean(item.text, in: language))
            XCTAssertEqual(found.map(describe).joined(separator: ", "), item.expected, item.text)
        }
    }

    /// "12 month", "4.8 numberOrDate(day: 8)" or, for a doubtful number, "? plain"
    private func describe(_ amount: KoreanNumberParser.Amount) -> String {
        let isWhole = amount.value == amount.value.rounded()
        let value = isWhole ? String(Int(amount.value)) : String(amount.value)
        return "\(amount.isCertain ? value : "?") \(amount.kind)"
    }

    func testTranslatorGetsWesternYearsAndDiscounts() {
        let cases: [(text: String, language: SourceLanguage, expected: String)] = [
            ("令和8年12月28日", .japanese, "2026年12月28日"), ("平成元年", .japanese, "1989年"),
            ("最大3割引", .japanese, "最大30%引"), ("2〜3割", .japanese, "20%〜30%"), ("役割", .japanese, "役割"),
            ("8.5折", .simplifiedChinese, "8.5折"), ("已售1.2w+", .simplifiedChinese, "已售1.2万+"),
            ("日利率万分之5", .simplifiedChinese, "日利率0.05%"), ("首付3成", .simplifiedChinese, "首付30%"),
            ("千分之三", .traditionalChinese, "0.3%"), ("3成團", .traditionalChinese, "3成團"),
        ]
        for item in cases {
            XCTAssertEqual(NumberNotation.western(item.text, in: item.language), item.expected)
        }
    }

    /// The random amounts of the Korean test with the units of the other languages.
    func testRandomAmountsAreReadBackExactly() {
        let units: [(language: SourceLanguage, own: [String: String])] = [
            (.japanese, ["조": "兆", "억": "億", "만": "万"]),
            (.simplifiedChinese, ["조": "万亿", "억": "亿", "만": "万"]),
            (.traditionalChinese, ["조": "兆", "억": "億", "만": "萬"]),
        ]
        let shared = ["천": "千", "백": "百", "십": "十"]
        var random = SeededRandom(state: 2027)
        var mistakes: [String] = []
        var unclearCount = 0
        for (language, own) in units {
            let money = language == .japanese ? "円" : "元"
            for _ in 0..<5_000 {
                let sample = AmountSample(using: &random)
                let text = sample.text.map { own[String($0)] ?? shared[String($0)] ?? String($0) }.joined() + money
                let isClear = NumberNotation.isClear(text, in: language)
                let english = "\(AmountSample.grouped(sample.value)) \(language.currency)"
                let expected = sample.isDoubtful || !isClear ? nil : english
                let result = FixedTranslation.amount(text, in: language)
                if result != expected { mistakes.append("\(text): \(result ?? "nil"), expected \(expected ?? "nil")") }
                if !isClear && !sample.isDoubtful { unclearCount += 1 }
            }
        }
        XCTAssertTrue(mistakes.isEmpty, "\(mistakes.count) mistakes: \(mistakes.prefix(10))")
        // "1万2元" may be 12,000 or 10,002. That should stay the exception.
        XCTAssertLessThan(unclearCount, 1_000)
    }

    func testVeryLongTextsDoNotHang() {
        let start = Date()
        for language in [SourceLanguage.japanese, .traditionalChinese] {
            let texts = [
                "8", "1,", "3千", "万", "万 ", "一", "1~", "8.5折", "3割", "多", "12-", "令和",
                "三十", "百分之", "3成", "1w",
            ]
            for text in texts {
                let long = String(repeating: text, count: 1_000) + "元"
                _ = NumberGuard.isSuspicious(source: long, in: language, english: long)
                _ = FixedTranslation.lookup(long, in: language)
            }
        }
        XCTAssertLessThan(Date().timeIntervalSince(start), 10)
    }
}

/// Texts from Japanese and Chinese apps with likely translations.
final class ForeignNumberGuardTests: XCTestCase {
    func testJapanese() {
        let correct: [(source: String, english: String)] = [
            ("残高 1億2,000万円", "Balance 120 million yen"), ("1万円割引", "10,000 yen off"),
            ("最大3割引クーポン", "Up to 30% off coupon"),
            ("12月28日(月) 午後3時30分にお届け予定", "Scheduled for delivery on Monday, December 28 at 3:30 PM"),
            ("営業時間 9:00〜18:00", "Business hours 9:00 AM to 6:00 PM"),
            ("パスワードを3か月ごとに変更してください", "Please change your password every 3 months"),
            ("パスワードを3か月ごとに変更してください", "Please change your password every three months"),
            ("3〜5万円", "30,000 to 50,000 yen"), ("ポイント2倍", "Double points"), ("ポイント10倍", "10x points"),
            ("1名様", "1 person"), ("1日1回", "Once a day"), ("1泊2日", "1 night 2 days"),
            ("1か月無料", "Free for one month"), ("1か月無料", "One month free"), ("1年間無料", "Free for a year"),
            ("令和8年12月28日", "December 28, 2026"), ("2026年12月", "December 2026"), ("24時間営業", "Open 24 hours"),
            ("徒歩5分", "5 minutes walk"), ("100万人突破", "Over 1 million people"), ("残り3点", "Only 3 left"),
            ("税込1,100円(税抜1,000円)", "1,100 yen including tax (1,000 yen excluding tax)"),
            ("送料無料 3,980円以上", "Free shipping on orders over 3,980 yen"), ("第1回", "1st"),
            ("12時から13時まで", "From noon to 1 PM"), ("15時30分発", "Departs at 3:30 PM"), ("千円から", "From 1,000 yen"),
            ("数千円", "Several thousand yen"), ("三割引", "30% off"), ("1時間30分", "1 hour 30 minutes"),
            ("3時間以内", "Within 3 hours"), ("半額", "Half price"), ("5,000円分", "5,000 yen worth"),
            ("50%オフ", "50% off"),
        ]
        let wrong: [(source: String, english: String)] = [
            ("残高 1億2,000万円", "Balance 12 million yen"), ("1万円割引", "1,000 yen off"),
            ("最大3割引クーポン", "Up to 3% off coupon"), ("最大3割引クーポン", "Up to 70% off coupon"),
            ("12月28日(月) 午後3時30分にお届け予定", "Scheduled for delivery on Monday, November 28 at 3:30 PM"),
            ("営業時間 9:00〜18:00", "Business hours 9:00-19:00"), ("3〜5万円", "3 to 50,000 yen"),
            ("令和8年12月28日", "December 28, 2025"), ("徒歩5分", "15 minutes on foot"),
            ("100万人突破", "Over 100 million people"),
            ("税込1,100円(税抜1,000円)", "1,100 yen including tax (1,100 yen excluding tax)"), ("三割引", "3% off"),
            ("3万五千円", "35,000 yen"), ("3万五千円", "30,000 yen"), ("3時間以内", "Within 5 hours"),
            (",234円お得", "Save 234 yen"),
        ]
        check(correct: correct, wrong: wrong, in: .japanese)
    }

    func testSimplifiedChinese() {
        let correct: [(source: String, english: String)] = [
            ("1.2万元", "12,000 yuan"), ("已售1.5万+", "15,000+ sold"), ("满300减40", "40 off for orders over 300"),
            ("限时8折", "Limited time 20% off"), ("8.5折", "15% off"), ("低至3折", "Up to 70% off"),
            ("请每3个月修改一次密码", "Please change your password every 3 months"),
            ("预计12月28日(周一)下午3点30分送达", "Expected delivery at 3:30 PM on Monday, December 28"),
            ("12-28 15:30", "12-28 15:30"), ("下单时间 12-28 15:30", "Order time: December 28, 15:30"),
            ("下单时间 12-28 15:30", "Order time 12-28 15:30"), ("2亿用户", "200 million users"),
            ("买1送1", "Buy one get one free"), ("第2件半价", "Second item half price"),
            ("3到5天送达", "Delivered in 3 to 5 days"), ("3到5万元", "30,000 to 50,000 yuan"), ("距您5千米", "5 km from you"),
            ("5公里", "5 km"), ("24小时营业", "Open 24 hours"), ("9成新", "90% new"), ("已售1.2w+", "12,000+ sold"),
            ("65W充电", "65W charging"), ("全场八折", "20% off storewide"), ("八五折", "15% off"),
            ("统一折扣", "Uniform discount"), ("第一百货", "First Department Store"),
            ("日利率万分之5", "Daily interest rate 0.05%"), ("手续费千分之3", "Handling fee 0.3%"), ("百分之二十五", "25%"),
            ("费率3.5‰", "Rate 0.35%"), ("首付3成", "30% down payment"), ("贷款7成", "70% loan"),
            ("2成人1儿童", "2 adults, 1 child"), ("满3成团", "Group deal from 3 people"), ("一万五千元", "15,000 yuan"),
            ("地铁1号线", "Subway Line 1"), ("4.8分", "4.8 points"), ("100元优惠券", "100 yuan coupon"),
            ("满千8折", "20% off when you spend 1,000"),
            ("还剩3件", "Only 3 left"), ("2小时30分钟", "2 hours 30 minutes"), ("好评率98%", "98% positive reviews"),
        ]
        let wrong: [(source: String, english: String)] = [
            ("1.2万元", "1.2 million yuan"), ("已售1.5万+", "1.5 million+ sold"), ("限时8折", "Limited time 80% off"),
            ("限时8折", "8% off for a limited time"),
            ("预计12月28日(周一)下午3点30分送达", "Expected delivery at 3:30 PM on Monday, December 29"),
            ("2亿用户", "2 billion users"), ("月薪1万2", "Monthly salary 12,000"), ("3到5万元", "3 to 50,000 yuan"),
            ("距您5千米", "5,000 km from you"), ("已售1.2w+", "1.2+ sold"), ("已售1.2w+", "1.2k+ sold"),
            ("1.2w人付款", "1.2 people paid"), ("全场八折", "80% off storewide"), ("全场八折", "8% off storewide"),
            ("八五折", "85% off"), ("两万积分", "2,000 points"), ("日利率万分之5", "Daily interest rate 5%"),
            ("手续费千分之3", "Handling fee 3%"), ("百分之二十五", "2.5%"), ("费率3.5‰", "Rate 3.5%"),
            ("首付3成", "3% down payment"), ("1万五千元", "10,000 yuan"), ("一万五千元", "1,500 yuan"),
            ("佣金万2.5", "Commission 2.5%"), ("佣金万25", "Commission 25%"), ("印花税千1.5", "Stamp duty 1.5%"),
        ]
        check(correct: correct, wrong: wrong, in: .simplifiedChinese)
    }

    func testTraditionalChinese() {
        let correct: [(source: String, english: String)] = [
            ("1.2萬元", "12,000 yuan"), ("滿300減40 限時8折", "40 off 300, 20% off for a limited time"),
            ("預計12月28日(週一)下午3點30分送達", "Expected to arrive on Monday, December 28 at 3:30 PM"),
            ("累積100點", "Accumulate 100 points"), ("10點折1元", "10 points for 1 dollar"),
            ("買1送1", "Buy one get one free"), ("3萬5千元", "35,000 yuan"), ("市值1.2兆元", "Market cap 1.2 trillion"),
        ]
        let wrong: [(source: String, english: String)] = [
            ("滿300減40 限時8折", "40 off 300, 80% off for a limited time"), ("3萬5千元", "3,500 yuan"),
            (",234元", "234 yuan"),
        ]
        check(correct: correct, wrong: wrong, in: .traditionalChinese)
    }

    private func check(
        correct: [(source: String, english: String)], wrong: [(source: String, english: String)],
        in language: SourceLanguage
    ) {
        for (source, english) in correct {
            XCTAssertFalse(
                NumberGuard.isSuspicious(source: source, in: language, english: english), "\(source) - \(english)"
            )
        }
        for (source, english) in wrong {
            XCTAssertTrue(
                NumberGuard.isSuspicious(source: source, in: language, english: english), "\(source) - \(english)"
            )
        }
    }
}
