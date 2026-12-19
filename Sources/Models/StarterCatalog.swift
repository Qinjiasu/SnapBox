import Foundation

/// The cards a fresh install already holds. They never count against the free limit.
enum StarterCatalog {

    static let all: [ShortcutItem] = ai + web3 + tools + social + reading + finance

    /// Same cards looked up by title, used when an installed box picks up a changed address.
    static let byTitle: [String: ShortcutItem] = Dictionary(
        all.map { ($0.title, $0) }, uniquingKeysWith: { first, _ in first }
    )

    private static let ai: [ShortcutItem] = [
        ShortcutItem(title: "ChatGPT", urlString: "https://chatgpt.com",
                     category: .ai, symbolName: "bubble.left.and.bubble.right",
                     colorHex: "#1FA971", isBuiltIn: true),
        ShortcutItem(title: "Claude", urlString: "https://claude.ai",
                     category: .ai, symbolName: "sparkles",
                     colorHex: "#E4453A", isBuiltIn: true),
        ShortcutItem(title: "Gemini", urlString: "https://gemini.google.com",
                     category: .ai, symbolName: "wand.and.stars",
                     colorHex: "#3C7BF0", isBuiltIn: true),
        ShortcutItem(title: "Grok", urlString: "https://grok.com",
                     category: .ai, symbolName: "bolt",
                     colorHex: "#1F2937", isBuiltIn: true),
        ShortcutItem(title: "DeepSeek", urlString: "https://chat.deepseek.com",
                     category: .ai, symbolName: "magnifyingglass",
                     colorHex: "#7B57E0", isBuiltIn: true),
        ShortcutItem(title: "Perplexity", urlString: "https://www.perplexity.ai",
                     category: .ai, symbolName: "globe",
                     colorHex: "#22A6C4", isBuiltIn: true),
        ShortcutItem(title: "Kimi", urlString: "https://kimi.moonshot.cn",
                     category: .ai, symbolName: "text.bubble",
                     colorHex: "#6B7280", isBuiltIn: true),
        ShortcutItem(title: "豆包", urlString: "https://www.doubao.com",
                     category: .ai, symbolName: "cpu",
                     colorHex: "#3C7BF0", isBuiltIn: true)
    ]

    private static let web3: [ShortcutItem] = [
        ShortcutItem(title: "Tape NFT", urlString: "https://tapenft.gegesuiyuan.workers.dev",
                     category: .web3, symbolName: "chart.line.uptrend.xyaxis",
                     colorHex: "#F08A24", isBuiltIn: true),
        ShortcutItem(title: "DexScreener", urlString: "https://dexscreener.com",
                     category: .web3, symbolName: "chart.bar.xaxis",
                     colorHex: "#22A6C4", isBuiltIn: true),
        ShortcutItem(title: "Polymarket", urlString: "https://polymarket.com",
                     category: .web3, symbolName: "chart.pie",
                     colorHex: "#3C7BF0", isBuiltIn: true),
        ShortcutItem(title: "Uniswap", urlString: "https://app.uniswap.org",
                     category: .web3, symbolName: "arrow.left.arrow.right",
                     colorHex: "#D64BA0", isBuiltIn: true),
        // 以下是 QGG 的专属邀请位，打开即带他的返佣码。
        ShortcutItem(title: "Coinbase", urlString: "https://advanced.coinbase.com/join/HQC2RJK",
                     category: .web3, symbolName: "bitcoinsign.circle",
                     colorHex: "#3C7BF0", isBuiltIn: true),
        ShortcutItem(title: "OKX", urlString: "https://okx.com/join/GSKMCBPW",
                     category: .web3, symbolName: "circle.hexagongrid",
                     colorHex: "#1F2937", isBuiltIn: true),
        ShortcutItem(title: "Binance",
                     urlString: "https://www.bsmkweb.net/referral/earn-together/refer2earn-usdc/claim?hl=zh-CN&ref=GRO_28502_YGI8V&utm_source=referral_entrance",
                     category: .web3, symbolName: "cube",
                     colorHex: "#F08A24", isBuiltIn: true),
        ShortcutItem(title: "Bybit", urlString: "https://www.bybit.com/invite?ref=WLWZOA3",
                     category: .web3, symbolName: "wallet.pass",
                     colorHex: "#1F2937", isBuiltIn: true),
        ShortcutItem(title: "Bitget", urlString: "https://partner.bitget.store/bg/gsrxktec",
                     category: .web3, symbolName: "hexagon",
                     colorHex: "#22A6C4", isBuiltIn: true),
        ShortcutItem(title: "Gate.io",
                     urlString: "https://www.gate.com/zh-tw/referral/registry?ref=VLFHVVWKUW&ref_type=103&page=earnVoucher&utm_cmp=PEYEQdSb&source=referral_earn_voucher&share_type=h5&invite_code=VLFHVVWKUW&share_id=Sf_rv8Cmj8rIsgchBudtk",
                     category: .web3, symbolName: "building.columns",
                     colorHex: "#E4453A", isBuiltIn: true),
        ShortcutItem(title: "MEXC", urlString: "https://s.mexc.com/referral/LIqwkIxppz",
                     category: .web3, symbolName: "tag",
                     colorHex: "#1FA971", isBuiltIn: true),
        ShortcutItem(title: "OneKey", urlString: "https://onekey.so/r/V3KR8F",
                     category: .web3, symbolName: "lock.shield",
                     colorHex: "#7B57E0", isBuiltIn: true),
        ShortcutItem(title: "烈日王城", urlString: "https://partner.tapegame.org/r/sj766j",
                     category: .web3, symbolName: "gamecontroller",
                     colorHex: "#F08A24", isBuiltIn: true),
        ShortcutItem(title: "Etherscan", urlString: "https://etherscan.io",
                     category: .web3, symbolName: "magnifyingglass",
                     colorHex: "#6B7280", isBuiltIn: true)
    ]

    private static let tools: [ShortcutItem] = [
        ShortcutItem(title: "三观计算器", urlString: "https://qinjiasu.github.io/ValuesCalc/calc.html",
                     category: .tools, symbolName: "dollarsign.circle",
                     colorHex: "#F08A24", isBuiltIn: true),
        ShortcutItem(title: "Google 翻译", urlString: "https://translate.google.com",
                     category: .tools, symbolName: "character.bubble",
                     colorHex: "#3C7BF0", isBuiltIn: true),
        ShortcutItem(title: "SnapBox 官网", urlString: "https://qinjiasu.github.io/SnapBox/",
                     category: .tools, symbolName: "shippingbox",
                     colorHex: "#7B57E0", isBuiltIn: true)
    ]

    private static let social: [ShortcutItem] = [
        ShortcutItem(title: "X", urlString: "https://x.com",
                     category: .social, symbolName: "at",
                     colorHex: "#1F2937", isBuiltIn: true),
        ShortcutItem(title: "GitHub", urlString: "https://github.com",
                     category: .social, symbolName: "chevron.left.forwardslash.chevron.right",
                     colorHex: "#6B7280", isBuiltIn: true),
        ShortcutItem(title: "YouTube", urlString: "https://www.youtube.com",
                     category: .social, symbolName: "play.rectangle",
                     colorHex: "#E4453A", isBuiltIn: true),
        ShortcutItem(title: "小红书", urlString: "https://www.xiaohongshu.com",
                     category: .social, symbolName: "book",
                     colorHex: "#E4453A", isBuiltIn: true),
        ShortcutItem(title: "哔哩哔哩", urlString: "https://www.bilibili.com",
                     category: .social, symbolName: "video",
                     colorHex: "#22A6C4", isBuiltIn: true),
        ShortcutItem(title: "Telegram", urlString: "https://web.telegram.org",
                     category: .social, symbolName: "paperplane",
                     colorHex: "#3C7BF0", isBuiltIn: true)
    ]

    private static let reading: [ShortcutItem] = [
        ShortcutItem(title: "Hacker News", urlString: "https://news.ycombinator.com",
                     category: .reading, symbolName: "newspaper",
                     colorHex: "#F08A24", isBuiltIn: true),
        ShortcutItem(title: "少数派", urlString: "https://sspai.com",
                     category: .reading, symbolName: "book",
                     colorHex: "#E4453A", isBuiltIn: true),
        ShortcutItem(title: "知乎", urlString: "https://www.zhihu.com",
                     category: .reading, symbolName: "text.bubble",
                     colorHex: "#3C7BF0", isBuiltIn: true)
    ]

    private static let finance: [ShortcutItem] = [
        ShortcutItem(title: "TradingView", urlString: "https://www.tradingview.com",
                     category: .finance, symbolName: "chart.line.uptrend.xyaxis",
                     colorHex: "#3C7BF0", isBuiltIn: true),
        ShortcutItem(title: "雪球", urlString: "https://xueqiu.com",
                     category: .finance, symbolName: "flame",
                     colorHex: "#E4453A", isBuiltIn: true)
    ]
}
