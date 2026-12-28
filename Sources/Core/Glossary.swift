/// Fixed translations for short app labels. Machine translation has no context for a
/// single word, so "확인" may come out as "Check" instead of "OK".
/// Keys are written without spaces.
enum Glossary {
    static func lookup(_ text: String) -> String? {
        entries[normalise(text)]
    }

    private static func normalise(_ text: String) -> String {
        let compact = text.filter { !$0.isWhitespace }
        let trailing: Set<Character> = [">", "›", "〉", ".", ":", "!"]
        let end = compact.lastIndex { !trailing.contains($0) }
        return end.map { String(compact[...$0]) } ?? compact
    }

    private static let entries: [String: String] = [
        // Buttons
        "확인": "OK", "취소": "Cancel", "닫기": "Close", "완료": "Done", "다음": "Next",
        "이전": "Previous", "뒤로": "Back", "저장": "Save", "삭제": "Delete", "수정": "Edit",
        "편집": "Edit", "변경": "Change", "추가": "Add", "등록": "Register", "신청": "Apply",
        "신청하기": "Apply", "해지": "End service", "해제": "Turn off", "선택": "Select",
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

        // Navigation
        "홈": "Home", "메뉴": "Menu", "전체메뉴": "Full menu", "설정": "Settings",
        "알림": "Notifications", "알림설정": "Notification settings", "마이": "My page",
        "마이페이지": "My page", "내정보": "My info", "프로필": "Profile", "이벤트": "Events",
        "혜택": "Benefits", "공지사항": "Notices", "고객센터": "Customer service",
        "자주묻는질문": "FAQ", "문의하기": "Contact us", "1:1문의": "1:1 inquiry",
        "약관": "Terms", "이용약관": "Terms of use", "개인정보처리방침": "Privacy policy",
        "로그인": "Log in", "로그아웃": "Log out", "회원가입": "Sign up", "회원탈퇴": "Delete account",
        "즐겨찾기": "Favourites", "최근": "Recent", "추천": "Recommended", "인기": "Popular",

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

        // Units drawn apart from their number, as in "[ 120 ] 만원"
        "원": "won", "천원": "×1,000 won", "만원": "×10,000 won", "백만원": "×1,000,000 won",
        "억원": "×100,000,000 won", "개": "pcs", "명": "people", "건": "items",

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

        // Transport and places
        "출발": "Departure", "도착": "Arrival", "출발지": "From", "도착지": "To",
        "길찾기": "Directions", "지도": "Map", "내위치": "My location", "주변": "Nearby",
        "버스": "Bus", "지하철": "Subway", "택시": "Taxi", "택시호출": "Call a taxi", "호출하기": "Call",
        "도보": "Walk", "환승": "Transfer (change line)", "정류장": "Bus stop", "예매": "Book tickets",
        "예약": "Reservation", "예약하기": "Reserve", "예약취소": "Cancel reservation",
        "왕복": "Round trip", "편도": "One way", "좌석": "Seat", "매진": "Sold out",

        // Status and time
        "오전": "AM", "오후": "PM", "오늘": "Today", "어제": "Yesterday", "내일": "Tomorrow", "진행중": "In progress",
        "대기중": "Waiting", "접수완료": "Received", "처리완료": "Processed", "종료": "Ended",
        "마감": "Closed", "영업중": "Open now", "영업종료": "Closed now", "휴무": "Day off",
        "필터": "Filter", "정렬": "Sort", "최신순": "Newest first", "인기순": "Most popular",
        "거리순": "Nearest first", "낮은가격순": "Lowest price", "높은가격순": "Highest price",
    ]
}
