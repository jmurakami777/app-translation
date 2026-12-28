/// Mainland China writes simplified characters, Taiwan and Hong Kong traditional ones.
/// They also use different words: "log in" is 登录 in one and 登入 in the other.
extension Glossary {
    static let simplifiedChinese = chinese.merging(simplifiedOnly) { _, own in own }
    static let traditionalChinese = chinese.merging(traditionalOnly) { _, own in own }

    /// Labels that look the same in both.
    private static let chinese: [String: String] = [
        // Buttons
        "取消": "Cancel", "完成": "Done", "下一步": "Next", "上一步": "Previous", "返回": "Back", "保存": "Save",
        "修改": "Change", "更改": "Change", "新增": "Add", "清除": "Clear", "分享": "Share", "提交": "Submit",
        "更多": "More", "查看": "View", "查看更多": "See more", "查看全部": "View all", "全部": "All", "收起": "Collapse",
        "是": "Yes", "否": "No", "好": "OK", "好的": "OK", "知道了": "Got it", "我知道了": "Got it", "同意": "Agree",
        "不同意": "Do not agree", "不再提示": "Don't show again", "更新": "Update", "立即更新": "Update now", "重置": "Reset",

        // Navigation
        "通知": "Notifications", "我的": "My page", "客服": "Customer service",
        "收藏": "Favourites", "最近": "Recent", "排行榜": "Rankings",
        "已收藏": "Saved",

        // Sign-in and identity
        "姓名": "Full name", "姓": "Last name", "出生日期": "Date of birth", "生日": "Birthday",
        "男": "Male", "女": "Female", "地址": "Address", "城市": "City", "必填": "Required",

        // Banking and payment
        "存款": "Deposit", "收款": "Receive money", "收款人": "Payee", "付款人": "Payer", "付款": "Pay", "支付": "Pay",
        "立即付款": "Pay now", "立即支付": "Pay now", "付款方式": "Payment method", "支付方式": "Payment method",
        "分期付款": "Instalments", "信用卡": "Credit card", "有效期": "Valid until", "退款": "Refund", "待付款": "To pay",
        "未付款": "Unpaid", "免息": "Interest-free", "件": "pcs", "人": "people", "天": "days", "次": "times",
        "基金": "Funds", "年利率": "Annual interest rate",

        // Shopping and delivery
        "商品": "Products", "折扣": "Discount", "立即使用": "Use now", "配送": "Delivery", "物流": "Shipping",
        "查看物流": "Track delivery", "收件人": "Recipient", "寄件人": "Sender", "自取": "Pickup",
        "新品": "New arrivals",

        // Transport and places
        "目的地": "Destination", "附近": "Nearby", "步行": "Walk", "出口": "Exit", "入口": "Entrance", "酒店": "Hotels",
        "座位": "Seat", "成人": "Adult", "日期": "Date", "入住": "Check-in", "退房": "Check-out",
        "交通": "Transport", "去程": "Outbound", "回程": "Return trip", "乘客": "Passengers", "取票": "Collect tickets",
        "退票": "Refund tickets",

        // Status and time
        "上午": "AM", "下午": "PM", "中午": "Noon", "晚上": "Evening", "今天": "Today", "今日": "Today", "昨天": "Yesterday",
        "明天": "Tomorrow", "本月": "This month", "已完成": "Completed", "已取消": "Cancelled", "休息中": "Closed now",
        "排序": "Sort", "最新": "Newest", "星期一": "Monday", "星期二": "Tuesday", "星期三": "Wednesday",
        "星期四": "Thursday", "星期五": "Friday", "星期六": "Saturday", "星期日": "Sunday", "星期天": "Sunday",
    ]

    private static let simplifiedOnly: [String: String] = [
        // Buttons
        "确定": "OK", "确认": "Confirm", "关闭": "Close", "删除": "Delete", "编辑": "Edit", "添加": "Add", "申请": "Apply",
        "立即申请": "Apply now", "选择": "Select", "全选": "Select all", "搜索": "Search", "复制": "Copy", "发送": "Send",
        "跳过": "Skip", "稍后": "Later", "以后再说": "Later", "暂不": "Not now", "重试": "Try again", "再试一次": "Try again",
        "详情": "Details", "查看详情": "Details", "展开": "Expand", "开始": "Start", "立即开始": "Start now",
        "开始使用": "Get started", "继续": "Continue", "同意并继续": "Agree and continue", "拒绝": "Decline", "允许": "Allow",
        "不允许": "Don't allow", "不再显示": "Don't show again", "下载": "Download", "立即下载": "Download now", "打开": "Open",
        "查询": "Search", "开通": "Activate", "立即开通": "Activate now", "清除历史": "Clear history",

        // Navigation
        "首页": "Home", "主页": "Home", "菜单": "Menu", "设置": "Settings", "消息": "Messages", "活动": "Events",
        "福利": "Benefits", "推广": "Sponsored", "优惠": "Discounts", "个人中心": "My account", "个人资料": "Profile",
        "账号": "Account", "帐号": "Account",
        "联系客服": "Contact support", "在线客服": "Live chat", "常见问题": "FAQ", "联系我们": "Contact us", "帮助": "Help",
        "帮助中心": "Help centre", "用户协议": "User agreement", "服务条款": "Terms of service", "隐私政策": "Privacy policy",
        "登录": "Log in", "立即登录": "Log in now", "退出登录": "Log out", "注册": "Sign up", "立即注册": "Sign up now",
        "注销账号": "Delete account", "历史记录": "History", "浏览记录": "Browsing history", "足迹": "Browsing history",
        "推荐": "Recommended", "为你推荐": "For you", "猜你喜欢": "You may like", "热门": "Popular", "分类": "Categories",
        "发现": "Discover", "关注": "Follow", "已关注": "Following", "粉丝": "Followers", "通讯录": "Contacts",
        "朋友圈": "Moments", "小程序": "Mini programs", "视频": "Videos", "直播": "Live", "评论": "Comments",
        "扫一扫": "Scan", "扫码": "Scan code",
        "服务": "Services", "钱包": "Wallet", "出行": "Travel", "精选": "Top picks", "我的小程序": "My mini programs",
        "长辈模式": "Senior mode",

        // Sign-in and identity
        "用户名": "Username", "密码": "Password", "确认密码": "Confirm password", "忘记密码": "Forgot password",
        "忘记密码?": "Forgot password?", "手机号": "Mobile number", "手机号码": "Mobile number", "电话": "Phone",
        "联系电话": "Contact number", "邮箱": "Email", "电子邮箱": "Email", "性别": "Gender", "国籍": "Nationality",
        "实名认证": "Identity verification", "身份验证": "Identity verification", "身份证": "ID card",
        "身份证号": "ID card number", "护照": "Passport", "护照号码": "Passport number", "验证": "Verify",
        "验证码": "Verification code", "获取验证码": "Get code", "发送验证码": "Send code", "重新发送": "Resend",
        "人脸识别": "Face recognition", "指纹": "Fingerprint", "选填": "Optional", "省份": "Province",
        "详细地址": "Full address", "邮政编码": "Postal code",

        // Banking and payment
        "账户": "Account", "银行卡": "Bank card", "银行卡号": "Bank card number", "余额": "Balance",
        "账户余额": "Account balance", "可用余额": "Available balance", "转账": "Transfer", "转帐": "Transfer",
        "汇款": "Send money", "取款": "Withdrawal", "提现": "Withdraw", "交易记录": "Transactions",
        "交易明细": "Transactions", "账单": "Bills", "手续费": "Fee", "金额": "Amount", "储蓄卡": "Debit card",
        "贷款": "Loan", "保险": "Insurance", "汇率": "Exchange rate", "去支付": "Go to payment",
        "确认支付": "Confirm payment", "确认付款": "Confirm payment", "支付金额": "Amount to pay", "实付款": "Total paid",
        "付款码": "Payment code", "收款码": "Code to receive money", "收付款": "Pay or receive", "充值": "Top up",
        "立即充值": "Top up now", "红包": "Red packet", "发票": "Invoice", "收据": "Receipt", "积分": "Points",
        "元": "yuan", "万元": "×10,000 yuan", "亿元": "×100,000,000 yuan", "万": "×10,000", "万+": "×10,000+",
        "亿": "×100,000,000", "万人": "×10,000 people", "万件": "×10,000 pcs", "个": "pcs",
        "付钱": "Pay", "收钱": "Receive money", "付钱/收钱": "Pay/receive", "卡包": "Cards and passes",
        "零钱": "Wallet balance", "余额宝": "Yu'e Bao (money fund)", "花呗": "Huabei (credit)", "借呗": "Jiebei (loan)",
        "微信支付": "WeChat Pay", "支付宝": "Alipay", "免密支付": "Payment without password", "自动续费": "Automatic renewal",
        "取消自动续费": "Cancel automatic renewal", "添加银行卡": "Add a bank card", "绑定银行卡": "Link a bank card",
        "充话费": "Top up phone", "手机充值": "Top up phone", "话费充值": "Top up phone", "生活缴费": "Utility bills",
        "水电煤": "Utility bills", "转账记录": "Transfer history", "借钱": "Borrow money", "立即借钱": "Borrow now",
        "立即提额": "Raise the limit now", "闪电贷": "Instant loan",

        // Shopping and delivery
        "购物车": "Cart", "加入购物车": "Add to cart", "购买": "Buy", "立即购买": "Buy now", "立即抢购": "Buy now",
        "结算": "Checkout", "去结算": "Go to checkout", "订单": "Orders", "我的订单": "My orders", "全部订单": "All orders",
        "提交订单": "Place order", "确认订单": "Confirm order", "取消订单": "Cancel order", "订单详情": "Order details",
        "订单号": "Order number", "订单编号": "Order number", "再来一单": "Order again", "优惠券": "Coupons", "领取": "Get",
        "立即领取": "Get it now", "领券": "Get coupons", "去使用": "Use", "特价": "Special price", "秒杀": "Flash sale",
        "免费": "Free", "包邮": "Free delivery", "免运费": "Free delivery", "运费": "Delivery fee", "配送费": "Delivery fee",
        "收货地址": "Delivery address", "确认收货": "Goods received (pays the seller)", "待发货": "To ship", "待收货": "To receive",
        "待评价": "To review", "已发货": "Shipped", "运输中": "In transit", "派送中": "Out for delivery", "已签收": "Delivered",
        "快递": "Parcel delivery", "快递单号": "Tracking number", "自提": "Pickup", "外卖": "Food delivery",
        "打包": "Takeaway", "堂食": "Eat in", "售罄": "Sold out", "已售罄": "Sold out", "缺货": "Out of stock",
        "有货": "In stock", "退货": "Return", "换货": "Exchange", "退换货": "Returns and exchanges", "售后": "After-sales service",
        "评价": "Reviews", "数量": "Quantity", "颜色": "Colour", "尺码": "Size", "规格": "Options", "价格": "Price",
        "原价": "Original price", "合计": "Total", "总计": "Total", "小计": "Subtotal", "店铺": "Shop", "进店": "Visit shop",
        "超市": "Supermarket", "立即领券": "Get coupons now", "领券中心": "Coupon centre", "券后价": "Price after coupon",
        "到手价": "Final price", "预售": "Pre-sale", "尾款": "Remaining payment", "拼单": "Group order",
        "发起拼单": "Start a group order", "单独购买": "Buy alone", "抢": "Grab", "即将售罄": "Almost sold out",
        "申请退款": "Request a refund", "饮料": "Drinks", "零食": "Snacks", "手机数码": "Phones and electronics",
        "运动户外": "Sports and outdoors",

        // Transport and places
        "出发": "Departure", "到达": "Arrival", "出发地": "From", "起点": "Start", "终点": "End", "导航": "Navigate",
        "路线": "Route", "地图": "Map", "当前位置": "Current location", "我的位置": "My location", "换乘": "Change lines",
        "地铁": "Subway", "公交": "Bus", "出租车": "Taxi", "打车": "Get a taxi", "骑行": "Cycling", "驾车": "Drive",
        "火车": "Train", "高铁": "High-speed train", "火车票": "Train tickets", "机票": "Flights", "门票": "Tickets",
        "车站": "Station", "站台": "Platform", "时刻表": "Timetable", "票价": "Fare", "预约": "Book", "预订": "Book",
        "立即预订": "Book now", "取消预订": "Cancel booking", "往返": "Round trip", "单程": "One way", "儿童": "Child",
        "人数": "Number of people",
        "车次": "Train number", "检票口": "Ticket gate", "座位号": "Seat number", "乘车人": "Passenger",
        "一等座": "First class", "二等座": "Second class", "商务座": "Business class (top tier)", "硬座": "Hard seat",
        "硬卧": "Hard sleeper", "软卧": "Soft sleeper", "无座": "Standing (no seat)", "候补": "Waiting list",
        "改签": "Change ticket", "汽车票": "Coach tickets", "查询车票": "Search tickets",

        // Status and time
        "后天": "Day after tomorrow", "本周": "This week", "时间": "Time", "周一": "Mon", "周二": "Tue", "周三": "Wed",
        "周四": "Thu", "周五": "Fri", "周六": "Sat", "周日": "Sun", "进行中": "In progress", "处理中": "Processing",
        "审核中": "Under review", "已结束": "Ended", "营业中": "Open now", "营业时间": "Opening hours", "已打烊": "Closed now",
        "筛选": "Filter", "综合": "Best match", "综合排序": "Best match", "销量": "Sales", "距离最近": "Nearest first",
        "价格从低到高": "Lowest price", "价格从高到低": "Highest price",
    ]

    private static let traditionalOnly: [String: String] = [
        // Buttons
        "確定": "OK", "確認": "Confirm", "關閉": "Close", "刪除": "Delete", "編輯": "Edit", "變更": "Change",
        "儲存": "Save", "申請": "Apply", "立即申請": "Apply now", "選擇": "Select", "全選": "Select all", "套用": "Apply",
        "重設": "Reset", "搜尋": "Search", "搜索": "Search", "複製": "Copy", "傳送": "Send", "發送": "Send", "送出": "Submit",
        "跳過": "Skip", "略過": "Skip", "稍後": "Later", "以後再說": "Later", "重試": "Try again", "再試一次": "Try again",
        "看更多": "See more", "詳情": "Details", "查看詳情": "Details", "展開": "Expand", "開始": "Start",
        "立即開始": "Start now", "開始使用": "Get started", "繼續": "Continue", "同意並繼續": "Agree and continue",
        "拒絕": "Decline", "允許": "Allow", "不允許": "Don't allow", "不再顯示": "Don't show again", "下載": "Download",
        "立即下載": "Download now", "打開": "Open", "開啟": "Open",
        "查詢": "Search", "查看所有": "View all", "稍後使用": "Use later",

        // Navigation
        "首頁": "Home", "選單": "Menu", "設定": "Settings", "訊息": "Messages", "消息": "News", "活動": "Events", "優惠": "Discounts",
        "會員中心": "My account", "個人資料": "Profile", "帳號": "Account", "聯絡客服": "Contact support",
        "線上客服": "Live chat", "客服中心": "Customer service", "常見問題": "FAQ", "聯絡我們": "Contact us", "說明": "Info",
        "幫助": "Help", "服務條款": "Terms of service", "使用條款": "Terms of use", "隱私權政策": "Privacy policy",
        "隱私政策": "Privacy policy", "登入": "Log in", "立即登入": "Log in now", "登出": "Log out", "註冊": "Sign up",
        "立即註冊": "Sign up now", "刪除帳號": "Delete account", "歷史紀錄": "History", "瀏覽紀錄": "Browsing history",
        "我的最愛": "Favourites", "推薦": "Recommended", "為你推薦": "For you", "猜你喜歡": "You may like",
        "熱門": "Popular", "分類": "Categories", "探索": "Discover", "追蹤": "Follow", "追蹤中": "Following",
        "粉絲": "Followers", "影片": "Videos", "直播": "Live", "評論": "Comments", "留言": "Comments", "掃描": "Scan",
        "服務": "Services", "錢包": "Wallet", "精選": "Top picks", "優惠專區": "Offers",

        // Sign-in and identity
        "使用者名稱": "Username", "密碼": "Password", "確認密碼": "Confirm password", "忘記密碼": "Forgot password",
        "忘記密碼?": "Forgot password?", "手機號碼": "Mobile number", "電話": "Phone", "電話號碼": "Phone number",
        "聯絡電話": "Contact number", "電子郵件": "Email", "電子信箱": "Email", "信箱": "Email", "性別": "Gender",
        "國籍": "Nationality", "身分驗證": "Identity verification", "身分證字號": "National ID number", "護照": "Passport",
        "護照號碼": "Passport number", "驗證": "Verify", "驗證碼": "Verification code", "取得驗證碼": "Get code",
        "發送驗證碼": "Send code", "重新發送": "Resend", "重新傳送": "Resend", "人臉辨識": "Face recognition",
        "指紋": "Fingerprint", "選填": "Optional", "縣市": "City or county", "詳細地址": "Full address",
        "郵遞區號": "Postal code",

        // Banking and payment
        "帳戶": "Account", "銀行帳號": "Bank account number", "餘額": "Balance", "帳戶餘額": "Account balance",
        "可用餘額": "Available balance", "轉帳": "Transfer", "匯款": "Send money", "提款": "Withdrawal",
        "交易紀錄": "Transactions", "交易明細": "Transactions", "帳單": "Bill", "手續費": "Fee", "金額": "Amount",
        "金融卡": "Debit card", "貸款": "Loan", "保險": "Insurance", "匯率": "Exchange rate", "確認付款": "Confirm payment",
        "付款金額": "Amount to pay", "一次付清": "Pay in full", "結帳": "Checkout", "去結帳": "Go to checkout",
        "儲值": "Top up", "加值": "Top up", "發票": "Invoice", "電子發票": "E-invoice", "收據": "Receipt",
        "點數": "Points", "積分": "Points", "元": "NT$/HK$", "萬元": "×10,000 NT$/HK$",
        "億元": "×100,000,000 NT$/HK$", "萬": "×10,000", "萬+": "×10,000+", "億": "×100,000,000",
        "萬人": "×10,000 people", "萬件": "×10,000 pcs", "個": "pcs",
        "轉帳金額": "Transfer amount", "轉帳日期": "Transfer date", "確認轉帳": "Confirm transfer", "轉入帳號": "To account",
        "轉出帳號": "From account", "付款記錄": "Payment history", "付款紀錄": "Payment history",
        "全部交易": "All transactions", "連結信用卡": "Link a credit card", "貨到付款": "Cash on delivery",
        "先買後付": "Buy now, pay later", "自動續訂": "Automatic renewal", "增值": "Top up", "八達通": "Octopus card",
        "悠遊卡": "EasyCard", "投資": "Investments", "投資總覽": "Investment overview", "證券": "Securities",

        // Shopping and delivery
        "購物車": "Cart", "加入購物車": "Add to cart", "購買": "Buy", "立即購買": "Buy now", "直接購買": "Buy now",
        "訂單": "Orders", "我的訂單": "My orders", "全部訂單": "All orders", "下單": "Place order", "取消訂單": "Cancel order",
        "訂單詳情": "Order details", "訂單編號": "Order number", "優惠券": "Coupons", "折價券": "Coupons", "領取": "Get",
        "立即領取": "Get it now", "特價": "Special price", "限時特賣": "Flash sale", "免費": "Free",
        "免運": "Free delivery", "免運費": "Free delivery", "運費": "Delivery fee", "外送費": "Delivery fee", "外送": "Delivery",
        "收件地址": "Delivery address", "收貨地址": "Delivery address", "待出貨": "To ship", "待收貨": "To receive",
        "已出貨": "Shipped", "運送中": "In transit", "已送達": "Delivered", "宅配": "Home delivery",
        "超商取貨": "Pickup at a convenience store", "取貨": "Pickup", "外帶": "Takeaway", "內用": "Eat in",
        "售完": "Sold out", "已售完": "Sold out", "缺貨": "Out of stock", "退貨": "Return", "換貨": "Exchange",
        "評價": "Reviews", "數量": "Quantity", "顏色": "Colour", "尺寸": "Size", "規格": "Options", "價格": "Price",
        "原價": "Original price", "合計": "Total", "總計": "Total", "小計": "Subtotal", "總金額": "Total amount",
        "賣場": "Shop",
        "現金券": "Cash voucher", "即買即用": "Buy and use now", "新戶限定": "New customers only", "立即訂購": "Order now",
        "蝦幣": "Shopee Coins", "埋單": "Pay the bill", "吃喝": "Food and drink",

        // Transport and places
        "出發": "Departure", "抵達": "Arrival", "出發地": "From", "起點": "Start", "終點": "End", "導航": "Navigate",
        "路線": "Route", "地圖": "Map", "目前位置": "Current location", "轉乘": "Change lines", "捷運": "Metro",
        "地鐵": "Subway", "公車": "Bus", "巴士": "Bus", "計程車": "Taxi", "的士": "Taxi", "叫車": "Call a taxi",
        "火車": "Train", "高鐵": "High-speed train", "機票": "Flights", "門票": "Tickets", "飯店": "Hotels",
        "車站": "Station", "月台": "Platform", "時刻表": "Timetable", "票價": "Fare", "預約": "Book", "預訂": "Book",
        "立即預訂": "Book now", "來回": "Round trip", "單程": "One way", "兒童": "Child", "人數": "Number of people",
        "車次": "Train number", "自由座": "Non-reserved seat", "對號座": "Reserved seat", "商務艙": "Business class",
        "訂位": "Reserve", "候位": "Waiting list",

        // Status and time
        "後天": "Day after tomorrow", "本週": "This week", "時間": "Time", "週一": "Mon", "週二": "Tue", "週三": "Wed",
        "週四": "Thu", "週五": "Fri", "週六": "Sat", "週日": "Sun", "進行中": "In progress", "處理中": "Processing",
        "已結束": "Ended", "營業中": "Open now", "營業時間": "Opening hours", "公休": "Day off", "篩選": "Filter",
        "綜合排序": "Best match", "最熱銷": "Best selling", "距離最近": "Nearest first",
        "價格由低到高": "Lowest price", "價格由高到低": "Highest price",
    ]
}
