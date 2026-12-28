/// Fixed translations for short app labels. Machine translation has no context for a
/// single word, so "확인" may come out as "Check" instead of "OK".
/// Keys are written without spaces.
enum Glossary {
    /// Vision reads circles and arrows beside a label as one of these.
    private static let circles: Set<Character> = Set("①②③④⑤⑥⑦⑧⑨〇ⓘ")
    /// A magnifying glass, a circle and the arrow of a back button.
    private static let leadingIcons: Set<Character> = Set("QOく")
    private static let brackets: Set<Character> = Set("()[]「」『』【】")

    static func lookup(_ text: String, in language: SourceLanguage) -> String? {
        let labels = labels(in: language)
        let label = normalise(text)
        return labels[label] ?? labels[withoutIcons(label)]
    }

    private static func labels(in language: SourceLanguage) -> [String: String] {
        switch language {
        case .korean: korean
        case .japanese: japanese
        case .simplifiedChinese: simplifiedChinese
        case .traditionalChinese: traditionalChinese
        }
    }

    private static func normalise(_ text: String) -> String {
        let compact = text.filter { !$0.isWhitespace }
        let trailing: Set<Character> = [">", "›", "〉", ".", "。", ":", "!"]
        let end = compact.lastIndex { !trailing.contains($0) }
        return end.map { String(compact[...$0]) } ?? compact
    }

    /// "+추가", "く戻る" and "환율ⓘ" without their icons. Letters stay, because 不同意 is not 同意.
    private static func withoutIcons(_ label: String) -> String {
        func isText(_ character: Character) -> Bool {
            (character.isLetter || character.isNumber || brackets.contains(character)) && !circles.contains(character)
        }
        guard let start = label.firstIndex(where: { isText($0) && !leadingIcons.contains($0) }),
              let end = label.lastIndex(where: isText), start <= end else { return label }
        return String(label[start...end])
    }

    private static let korean: [String: String] = [
        // Buttons
        "확인": "OK", "취소": "Cancel", "닫기": "Close", "완료": "Done", "다음": "Next",
        "이전": "Previous", "뒤로": "Back", "저장": "Save", "삭제": "Delete", "수정": "Edit",
        "편집": "Edit", "변경": "Change", "추가": "Add", "등록": "Register", "신청": "Apply",
        "신청하기": "Apply", "해지": "Terminate", "선택": "Select",
        "전체선택": "Select all", "적용": "Apply", "초기화": "Reset", "검색": "Search",
        "공유": "Share", "공유하기": "Share", "복사": "Copy", "보내기": "Send", "전송": "Send",
        "건너뛰기": "Skip", "나중에": "Later", "나중에하기": "Later", "다시시도": "Try again",
        "재시도": "Retry", "더보기": "More", "자세히": "Details", "자세히보기": "Details",
        "상세보기": "Details", "전체보기": "View all", "전체": "All", "펼치기": "Expand",
        "접기": "Collapse", "시작하기": "Get started", "계속": "Continue", "계속하기": "Continue",
        "예": "Yes", "네": "Yes", "아니요": "No", "아니오": "No", "동의": "Agree",
        "동의하기": "Agree", "동의안함": "Do not agree", "거부": "Decline", "허용": "Allow",
        "허용안함": "Don't allow", "오늘하루보지않기": "Don't show again today",
        "오늘그만보기": "Don't show again today", "다시보지않기": "Don't show again",
        "업데이트": "Update", "다운로드": "Download", "조회": "View", "조회하기": "View",
        "적용하기": "Apply", "저장하기": "Save", "삭제하기": "Delete", "등록하기": "Register", "변경하기": "Change",
        "확인하기": "Check", "취소하기": "Cancel", "열기": "Open", "보기": "View", "설치": "Install", "재설정": "Reset",
        "사용하기": "Use", "가입하기": "Sign up", "모두": "All", "이용안내": "How it works", "안내": "Information",
        "유의사항": "Please note", "해지하기": "Terminate", "입력": "Enter", "새로고침": "Refresh", "스캔": "Scan",

        // Navigation
        "홈": "Home", "메뉴": "Menu", "전체메뉴": "Full menu", "설정": "Settings",
        "알림": "Notifications", "알림설정": "Notification settings", "마이": "My page",
        "마이페이지": "My page", "내정보": "My info", "프로필": "Profile", "이벤트": "Events",
        "혜택": "Benefits", "공지사항": "Notices", "고객센터": "Customer service",
        "자주묻는질문": "FAQ", "문의하기": "Contact us", "1:1문의": "1:1 inquiry",
        "약관": "Terms", "이용약관": "Terms of use", "개인정보처리방침": "Privacy policy",
        "로그인": "Log in", "로그아웃": "Log out", "회원가입": "Sign up", "회원탈퇴": "Delete account",
        "즐겨찾기": "Favourites", "최근": "Recent", "추천": "Recommended", "인기": "Popular",
        "카테고리": "Categories", "랭킹": "Ranking", "발견": "Discover", "뉴스": "News", "소식": "News", "채팅": "Chat",
        "친구": "Friends", "댓글": "Comments", "좋아요": "Like", "팔로우": "Follow", "구독": "Subscription", "신고": "Report / file",
        "관심": "Saved", "이용내역": "Usage history", "고객지원": "Support", "채팅상담": "Chat support", "내주변": "Near me",
        "사진": "Photos", "동영상": "Videos",

        // Sign-in and identity
        "아이디": "ID", "비밀번호": "Password", "비밀번호확인": "Confirm password",
        "비밀번호찾기": "Find password", "아이디찾기": "Find ID", "간편비밀번호": "PIN",
        "이름": "Name", "성명": "Full name", "생년월일": "Date of birth", "성별": "Gender",
        "남": "Male", "여": "Female", "남자": "Male", "여자": "Female", "국적": "Nationality",
        "내국인": "Korean national", "외국인": "Foreigner", "주소": "Address", "이메일": "Email",
        "휴대폰번호": "Mobile number", "전화번호": "Phone number", "통신사": "Mobile carrier",
        "알뜰폰": "Budget carrier (MVNO)", "주민등록번호": "Resident registration no.",
        "외국인등록번호": "Foreigner registration no.", "외국인등록증": "Residence card",
        "여권번호": "Passport no.", "본인인증": "Identity verification",
        "본인확인": "Identity verification", "휴대폰인증": "Phone verification",
        "인증번호": "Verification code", "인증번호받기": "Get code", "인증요청": "Request code",
        "재전송": "Resend", "인증하기": "Verify", "공동인증서": "Joint certificate",
        "금융인증서": "Financial certificate", "간편인증": "Simple verification",
        "생체인증": "Biometric sign-in", "지문": "Fingerprint",
        "전체동의": "Agree to all", "모두동의": "Agree to all", "필수": "Required",
        "(필수)": "(Required)", "[필수]": "[Required]", "(선택)": "(Optional)", "[선택]": "[Optional]",
        "비밀번호변경": "Change password", "비밀번호재설정": "Reset password", "계좌비밀번호": "Account password",
        "신분증": "ID card", "모바일신분증": "Mobile ID", "여권": "Passport", "운전면허증": "Driving licence",
        "영문이름": "Name in English", "얼굴인증": "Face verification", "우편번호": "Postal code",
        "상세주소": "Address details", "비회원": "Guest",

        // Banking and payment
        "계좌": "Account", "계좌번호": "Account number", "전체계좌": "All accounts", "잔액": "Balance",
        "출금가능금액": "Available balance", "이체": "Transfer", "이체하기": "Transfer",
        "계좌이체": "Bank transfer", "자동이체": "Auto transfer", "송금": "Send money",
        "송금하기": "Send money", "입금": "Deposit", "출금": "Withdrawal", "거래내역": "Transactions",
        "이체한도": "Transfer limit", "수수료": "Fee", "받는분": "Recipient", "보내는분": "Sender",
        "받는사람": "Recipient", "보내는사람": "Sender", "금액": "Amount", "예금": "Deposit account",
        "적금": "Savings plan", "대출": "Loan", "카드": "Card", "체크카드": "Debit card",
        "신용카드": "Credit card", "보험": "Insurance", "환전": "Currency exchange",
        "해외송금": "Send money abroad", "환율": "Exchange rate", "결제": "Payment",
        "결제하기": "Pay", "결제수단": "Payment method", "결제금액": "Amount to pay",
        "결제내역": "Payment history", "간편결제": "Quick pay", "일시불": "Pay in full",
        "할부": "Instalments", "충전": "Top up", "충전하기": "Top up", "환불": "Refund",
        "영수증": "Receipt", "현금영수증": "Cash receipt", "청구서": "Bill", "납부": "Pay bill",
        "납부하기": "Pay bill", "미납": "Unpaid", "포인트": "Points", "적립": "Earn points",
        "통장": "Bank account", "내계좌": "My accounts", "입출금통장": "Everyday account", "모임통장": "Group account",
        "은행": "Bank", "은행선택": "Select bank", "예금주": "Account holder", "출금계좌": "From account",
        "입금계좌": "To account", "이체금액": "Transfer amount", "이체내역": "Transfer history",
        "이체완료": "Transfer completed", "이체취소": "Cancel transfer", "송금완료": "Money sent",
        "내통장표시": "Note on my statement", "받는분통장표시": "Note for the recipient", "한도": "Limit",
        "금리": "Interest rate", "이자": "Interest", "결제일": "Payment date", "결제예정금액": "Amount due",
        "이용금액": "Amount spent", "승인": "Approval", "승인내역": "Approved payments", "승인취소": "Cancelled payment",
        "카드번호": "Card number", "유효기간": "Valid until", "분실신고": "Report a loss", "공과금": "Utility bills",
        "관리비": "Maintenance fee", "월세": "Monthly rent", "보증금": "Refundable deposit", "환급": "Refund",
        "주식": "Stocks", "국내주식": "Korean stocks", "해외주식": "Foreign stocks", "내투자": "My investments",
        "현재가": "Current price", "평가금": "Current value", "평가금액": "Current value", "매수": "Buy", "매도": "Sell",
        "원화": "Korean won", "달러": "US dollars",

        // Units drawn apart from their number, as in "[ 120 ] 만원"
        "원": "won", "천원": "×1,000 won", "만원": "×10,000 won", "백만원": "×1,000,000 won",
        "억원": "×100,000,000 won", "만": "×10,000", "억": "×100,000,000", "만명": "×10,000 people",
        "개": "pcs", "명": "people", "건": "items",

        // Shopping and delivery
        "장바구니": "Cart", "장바구니담기": "Add to cart", "담기": "Add to cart",
        "구매하기": "Buy", "바로구매": "Buy now", "주문": "Order", "주문하기": "Order",
        "주문내역": "Order history", "주문취소": "Cancel order", "찜": "Saved", "쿠폰": "Coupons",
        "쿠폰받기": "Get coupon", "받기": "Get", "할인": "Discount", "무료배송": "Free delivery",
        "배송": "Delivery", "배송비": "Delivery fee", "배송지": "Delivery address",
        "배송조회": "Track delivery", "배송중": "Out for delivery", "배송완료": "Delivered",
        "배달": "Delivery", "배달비": "Delivery fee", "포장": "Takeaway", "최소주문금액": "Minimum order",
        "품절": "Sold out", "반품": "Return", "교환": "Exchange", "리뷰": "Reviews", "후기": "Reviews",
        "수량": "Quantity", "옵션": "Options", "합계": "Total", "총결제금액": "Total to pay",
        "공동현관비밀번호": "Building entrance code", "문앞": "At the door", "요청사항": "Requests",
        "상품": "Products", "상품정보": "Product info", "상품평": "Reviews", "신상품": "New arrivals",
        "특가": "Special price", "세일": "Sale", "할인중": "On sale", "할인가": "Sale price", "판매가": "Price",
        "정가": "List price", "판매자": "Seller", "색상": "Colour", "사이즈": "Size", "주문번호": "Order number",
        "주문상세": "Order details", "주문완료": "Order placed", "결제완료": "Paid", "상품준비중": "Preparing the item",
        "배송준비중": "Preparing for delivery", "조리중": "Being cooked", "배달중": "Out for delivery",
        "배달완료": "Delivered", "배달주소": "Delivery address", "배달팁": "Delivery fee",
        "구매확정": "Finalise purchase (no returns)",
        "자주산상품": "Bought often", "로켓배송": "Rocket delivery", "새벽배송": "Dawn delivery", "오늘출발": "Ships today",
        "선물": "Gifts", "선물하기": "Send as a gift", "픽업": "Pickup", "매장": "Store", "가게": "Shop", "식품": "Food",
        "의류": "Clothing", "패션": "Fashion", "뷰티": "Beauty", "전자제품": "Electronics", "가전": "Appliances",
        "과일": "Fruit", "밀키트": "Meal kits", "총금액": "Total amount", "총상품금액": "Total for products",
        "품절임박": "Almost sold out",

        // Transport and places
        "출발": "Departure", "도착": "Arrival", "출발지": "From", "도착지": "To",
        "길찾기": "Directions", "지도": "Map", "내위치": "My location", "주변": "Nearby",
        "버스": "Bus", "지하철": "Subway", "택시": "Taxi", "택시호출": "Call a taxi", "호출하기": "Call",
        "도보": "Walk", "환승": "Transfer (change line)", "정류장": "Bus stop", "예매": "Book tickets",
        "예약": "Reservation", "예약하기": "Reserve", "예약취소": "Cancel reservation",
        "왕복": "Round trip", "편도": "One way", "좌석": "Seat", "매진": "Sold out",
        "출발역": "From station", "도착역": "To station", "출발시간": "Departure time", "도착시간": "Arrival time",
        "소요시간": "Travel time", "승차권": "Ticket", "승차권예매": "Book tickets", "승차": "Boarding", "하차": "Getting off",
        "어른": "Adult", "성인": "Adult", "어린이": "Child", "인원": "Number of people", "첫차": "First bus/train",
        "막차": "Last bus/train", "급행": "Express", "요금": "Fee", "예상요금": "Estimated fare", "대여": "Rent",
        "반납": "Return", "기차": "Train", "고속버스": "Express bus", "항공권": "Flights", "체크인": "Check-in",
        "체크아웃": "Check-out", "주차": "Parking", "병원": "Hospital", "약국": "Pharmacy",

        // Status and time
        "오전": "AM", "오후": "PM", "오늘": "Today", "어제": "Yesterday", "내일": "Tomorrow", "진행중": "In progress",
        "대기중": "Waiting", "접수완료": "Received", "처리완료": "Processed", "종료": "Ended",
        "마감": "Closed", "영업중": "Open now", "영업종료": "Closed now", "휴무": "Day off",
        "필터": "Filter", "정렬": "Sort", "최신순": "Newest first", "인기순": "Most popular",
        "거리순": "Nearest first", "낮은가격순": "Lowest price", "높은가격순": "Highest price",
        "이번주": "This week", "이번달": "This month", "날짜": "Date", "시간": "Time", "기간": "Period", "평일": "Weekdays",
        "주말": "Weekend", "공휴일": "Public holidays", "월요일": "Monday", "화요일": "Tuesday", "수요일": "Wednesday",
        "목요일": "Thursday", "금요일": "Friday", "토요일": "Saturday", "일요일": "Sunday", "영업시간": "Opening hours",
        "브레이크타임": "Break time", "라스트오더": "Last order", "처리중": "Processing", "준비중": "In preparation",
        "실패": "Failed", "예약중": "Reserved", "판매중": "For sale", "거래완료": "Deal completed",
    ]
}
