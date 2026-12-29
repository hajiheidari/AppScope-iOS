import Foundation

/// A starter catalog for validation, not an authoritative App Store directory.
struct AppTopic: Hashable {
    let title: String
    let purpose: String
    let tags: [String]
}

enum AppCatalog {
    static let unknown = "Unclassified"

    private static let entries: [(names: [String], title: String, purpose: String, tags: [String])] = [
        (["Snapseed"], "Photo editing", "Photo retouching and selective color correction", ["Retouching", "Color & filters"]),
        (["Lightroom", "Adobe Lightroom", "LR"], "Photo editing", "RAW editing, light and color correction", ["Color & filters", "RAW photos"]),
        (["Photoshop", "Photoshop Express", "PS Express"], "Photo editing", "Image compositing and retouching", ["Retouching", "Background removal"]),
        (["Picsart", "PicsArt"], "Photo editing", "Creative editing, collages and image effects", ["Collages", "Background removal"]),
        (["Remini"], "Photo editing", "AI photo enhancement and restoration", ["AI tools", "Photo enhancement"]),
        (["Photoroom", "PhotoRoom"], "Photo editing", "Product photos and background removal", ["AI tools", "Background removal", "Product photography"]),
        (["Facetune", "Facetune2"], "Photo editing", "Portrait retouching", ["Retouching"]),
        (["VSCO"], "Photo editing", "Photo filters and color styling", ["Color & filters"]),
        (["Pixelcut"], "Photo editing", "Product photo editing and background removal", ["AI tools", "Background removal", "Product photography"]),
        (["Pixelup", "EnhanceFox", "Topaz Photo"], "Photo editing", "Photo enhancement", ["AI tools", "Photo enhancement"]),
        (["Afterlight", "Darkroom", "Polarr", "Prequel", "Tezza", "RNI Films"], "Photo editing", "Photo styling and filters", ["Color & filters"]),
        (["Bazaart", "PhotoGrid", "PicCollage"], "Photo editing", "Collages and creative compositions", ["Collages", "Graphic design"]),
        (["TouchRetouch", "Cleanup"], "Photo editing", "Remove unwanted elements from photos", ["Retouching"]),
        (["Photoleap", "Lensa", "Fotor", "AirBrush", "YouCam Makeup", "BeautyPlus", "Meitu"], "Photo editing", "Creative photo or portrait enhancement", ["Retouching", "AI tools"]),
        (["CapCut", "VN", "VN Video Editor", "InShot", "Splice", "VLLO", "KineMaster", "Filmora", "PowerDirector", "iMovie", "LumaFusion", "Videoleap", "Videoshop", "Adobe Premiere Rush", "Edits"], "Video editing", "Clip editing, effects and video production", ["Social video"]),
        (["Captions", "Submagic"], "Video editing", "Captions and talking-head video tools", ["AI tools", "Social video"]),
        (["Canva", "Adobe Express", "GoDaddy Studio", "VistaCreate", "Desygner", "Procreate Pocket", "Figma"], "Graphic design", "Visual design and content creation", ["Social content"]),
        (["ChatGPT", "Claude", "Gemini", "Perplexity", "Grok", "Copilot", "Poe", "DeepSeek", "Meta AI", "Le Chat"], "AI tools", "General AI assistant", ["Writing", "Research"]),
        (["Midjourney", "Leonardo.Ai", "Leonardo AI", "Dream", "Imagine", "Ideogram"], "AI tools", "AI image creation", ["Graphic design"]),
        (["Runway", "Kling AI", "Hailuo AI", "Pika"], "AI tools", "AI video generation", ["Video editing"]),
        (["WhatsApp", "WA Business", "WhatsApp Business", "Telegram", "Signal", "Messenger", "Messages", "iMessage", "Viber", "BOTIM", "IMO", "Discord", "WeChat"], "Communication", "Messaging and communication", []),
        (["Instagram", "Facebook", "TikTok", "Snapchat", "Threads", "X", "Twitter", "Reddit", "Pinterest", "LinkedIn"], "Social media", "Social networking and content discovery", []),
        (["YouTube", "Netflix", "Disney+", "Prime Video", "Shahid", "StarzPlay", "Apple TV", "TV"], "Entertainment", "Video streaming", []),
        (["Spotify", "Music", "Apple Music", "Anghami", "SoundCloud", "Shazam", "Podcasts"], "Music & audio", "Music, podcasts or audio discovery", []),
        (["Audacity", "GarageBand", "BandLab", "Voice Memos"], "Music & audio", "Audio recording and production", []),
        (["Safari", "Chrome", "Firefox", "Edge", "Brave", "Opera"], "Web browsers", "Browse the web", []),
        (["Gmail", "Mail", "Outlook", "Spark", "Yahoo Mail"], "Email", "Email communication", ["Productivity"]),
        (["Notion", "Notes", "Google Keep", "Evernote", "Goodnotes", "Notability", "OneNote", "Bear"], "Productivity", "Notes and organization", []),
        (["Calendar", "Google Calendar", "Reminders", "Todoist", "TickTick", "Things", "Trello", "Asana", "ClickUp"], "Productivity", "Scheduling or task management", []),
        (["Slack", "Teams", "Microsoft Teams", "Zoom", "Google Meet", "Meet", "Webex"], "Communication", "Work messaging or meetings", ["Productivity"]),
        (["Word", "Excel", "PowerPoint", "Pages", "Numbers", "Keynote", "Docs", "Sheets", "Slides", "Microsoft 365"], "Documents", "Office documents and spreadsheets", ["Productivity"]),
        (["Files", "Drive", "Google Drive", "OneDrive", "Dropbox", "Documents", "Box"], "Files & storage", "File management or cloud storage", []),
        (["Adobe Acrobat", "Acrobat", "PDF Expert", "CamScanner", "Adobe Scan", "Microsoft Lens", "Scanner Pro", "iLovePDF"], "Documents", "PDF and document scanning", []),
        (["Maps", "Google Maps", "Waze", "S'hail", "RTA Dubai"], "Travel & transport", "Navigation or public transport", []),
        (["Uber", "Careem", "Bolt", "Yango", "inDrive"], "Travel & transport", "Transport and ride booking", []),
        (["Booking.com", "Booking", "Airbnb", "Agoda", "Trip.com", "Skyscanner", "Emirates", "flydubai"], "Travel & transport", "Travel and accommodation booking", []),
        (["Talabat", "Deliveroo", "Keeta", "Noon Food", "Careem Food"], "Food & delivery", "Food delivery", []),
        (["Amazon", "noon", "AliExpress", "Temu", "SHEIN", "dubizzle", "Namshi", "Carrefour", "Lulu"], "Shopping", "Online shopping or marketplace", []),
        (["Wio", "Wio Business", "Wio Personal", "ADCB", "FAB", "Mashreq", "Mashreq Neo", "Emirates NBD", "ENBD X", "Liv.", "DIB", "HSBC", "PayPal", "Wise", "Revolut"], "Finance", "Banking or payments", []),
        (["TradingView", "MetaTrader 4", "MetaTrader 5", "MT4", "MT5", "Binance", "Bybit", "Coinbase", "Kraken", "Investing.com"], "Finance", "Market information or trading", []),
        (["Health", "Fitness", "Strava", "Nike Run Club", "MyFitnessPal", "Fitbit", "WHOOP", "Garmin Connect"], "Health & fitness", "Fitness or health tracking", []),
        (["Duolingo", "Babbel", "Memrise", "Busuu", "Mondly", "Translate", "Google Translate"], "Education", "Language learning or translation", []),
        (["Khan Academy", "Coursera", "Udemy", "Quizlet", "AnkiMobile"], "Education", "Learning and study", []),
        (["Settings", "Calculator", "Clock", "Compass", "Measure", "Find My", "Shortcuts", "Weather", "Contacts", "Wallet", "App Store", "Camera", "Photos", "Phone", "FaceTime", "Tips", "Books", "Freeform", "Home", "Passwords"], "System tools", "Built-in iPhone utility", []),
        (["UAE PASS", "DubaiNow", "ICP UAE", "Dubai Police", "MOHRE", "TAMM", "Dubai REST"], "Government services", "UAE public or identity services", []),
        (["1Password", "Bitwarden", "Dashlane", "Authenticator", "Google Authenticator", "Microsoft Authenticator", "Authy", "NordVPN", "Proton VPN"], "Security", "Account security or VPN", []),
        (["Roblox", "Minecraft", "PUBG MOBILE", "Call of Duty", "Candy Crush Saga", "Clash of Clans", "Subway Surfers", "Genshin Impact"], "Games", "Gaming", [])
    ]

    private static let byName: [String: AppTopic] = {
        var result: [String: AppTopic] = [:]
        for entry in entries {
            let topic = AppTopic(title: entry.title, purpose: entry.purpose, tags: entry.tags)
            for name in entry.names { result[NameNormalizer.key(name)] = topic }
        }
        return result
    }()

    static func topic(for name: String) -> AppTopic? {
        byName[NameNormalizer.key(name)]
    }

    static var catalogCount: Int { byName.count }
}
