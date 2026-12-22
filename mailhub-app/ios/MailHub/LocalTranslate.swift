import Foundation

/// 本机翻译：只用内置词典在本机处理，正文永不上传。
/// 覆盖邮件高频词与短语；未覆盖词保留原文并明说。
enum LocalTranslate {
    private static let dict: [String: String] = [
        "hello": "你好", "hi": "你好", "dear": "亲爱的", "thank you": "谢谢", "thanks": "谢谢",
        "please": "请", "sorry": "抱歉", "regards": "此致", "best regards": "祝好",
        "sincerely": "诚挚地", "meeting": "会议", "schedule": "日程", "tomorrow": "明天",
        "today": "今天", "yesterday": "昨天", "morning": "上午", "afternoon": "下午",
        "evening": "晚上", "week": "周", "month": "月", "year": "年", "time": "时间",
        "date": "日期", "address": "地址", "phone": "电话", "email": "邮件",
        "password": "密码", "account": "账号", "login": "登录", "verification": "验证",
        "code": "验证码", "confirm": "确认", "cancel": "取消", "order": "订单",
        "payment": "付款", "invoice": "发票", "receipt": "收据", "delivery": "配送",
        "shipping": "发货", "tracking": "物流追踪", "refund": "退款", "price": "价格",
        "discount": "折扣", "offer": "优惠", "welcome": "欢迎", "congratulations": "恭喜",
        "important": "重要", "urgent": "紧急", "notice": "通知", "update": "更新",
        "security": "安全", "alert": "提醒", "warning": "警告", "success": "成功",
        "failed": "失败", "error": "错误", "download": "下载", "attachment": "附件",
        "document": "文件", "file": "文件", "report": "报告", "project": "项目",
        "team": "团队", "customer": "客户", "service": "服务", "support": "支持",
        "question": "问题", "answer": "回复", "information": "信息", "details": "详情",
        "click": "点击", "link": "链接", "website": "网站", "subscribe": "订阅",
        "unsubscribe": "退订", "free": "免费", "new": "新", "available": "可用",
        "check": "查看", "review": "审核", "approve": "批准", "approved": "已批准",
        "pending": "待处理", "completed": "已完成", "deadline": "截止日期",
        "reminder": "提醒", "invitation": "邀请", "event": "活动", "ticket": "票",
        "flight": "航班", "hotel": "酒店", "booking": "预订", "reservation": "预订",
        "your": "你的", "you": "你", "we": "我们", "our": "我们的", "this": "这",
        "the": "", "a": "", "an": "", "is": "是", "are": "是", "was": "是",
        "will": "将", "have": "有", "has": "有", "been": "已", "for": "为",
        "with": "与", "from": "来自", "to": "到", "and": "和", "or": "或",
        "in": "在", "on": "在", "at": "在", "of": "的", "if": "如果",
        "not": "不", "no": "不", "yes": "是", "now": "现在", "here": "这里",
        "there": "那里", "more": "更多", "all": "全部", "any": "任何",
        "your account": "你的账号", "verification code": "验证码",
        "reset password": "重置密码", "sign in": "登录", "sign up": "注册",
        "order confirmation": "订单确认", "shipping notification": "发货通知",
        "security alert": "安全提醒", "new message": "新消息",
        "ياخشىمۇسىز": "你好", "رەھمەت": "谢谢", "كەچۈرۈڭ": "对不起",
        "ئېلخەت": "邮件", "ئۇچۇر": "通知/消息", "مۇھىم": "重要"
    ]

    static func translateToChinese(_ text: String) -> (text: String, coverage: Double) {
        let words = text.split(whereSeparator: { $0.isWhitespace || $0.isNewline })
        guard !words.isEmpty else { return (text, 0) }
        var translated = 0
        var total = 0
        var output: [String] = []
        var i = 0
        let tokens = words.map(String.init)
        while i < tokens.count {
            // 先试双词短语
            if i + 1 < tokens.count {
                let pair = (tokens[i] + " " + tokens[i + 1]).lowercased()
                    .trimmingCharacters(in: CharacterSet.punctuationCharacters)
                if let hit = dict[pair] {
                    output.append(hit)
                    translated += 2
                    total += 2
                    i += 2
                    continue
                }
            }
            let raw = tokens[i]
            let key = raw.lowercased().trimmingCharacters(in: CharacterSet.punctuationCharacters)
            total += 1
            if let hit = dict[key] {
                if !hit.isEmpty { output.append(hit) }
                translated += 1
            } else {
                output.append(raw)
            }
            i += 1
        }
        return (output.joined(separator: " "), total == 0 ? 0 : Double(translated) / Double(total))
    }
}
