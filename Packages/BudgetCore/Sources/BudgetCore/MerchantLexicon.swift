import Foundation

/// Words and phrases that turn a merchant name into meanings ("concepts").
/// Concepts never name the user's categories: the model learns concept → category from the user's labels.
/// Phrases are lowercase, with words separated by one space. A word or phrase belongs to one concept only.
enum MerchantLexicon {
    /// Concept → the words and phrases that mean it. Synonyms share a concept, so a label on
    /// "Kaith Filling Station" also teaches "HP Petrol Pump".
    static let concepts: [String: [String]] = [
        // Vehicle
        "fuel": ["petrol", "diesel", "fuel", "fuels", "filling station", "filling point", "petrol pump", "pump",
                 "service station", "filling", "petroleum", "hpcl", "bpcl", "iocl", "indianoil", "indian oil",
                 "bharat petroleum", "hindustan petroleum", "nayara", "cng", "fuel station", "kisan sewa kendra"],
        "vehicle care": ["automobile", "automobiles", "autos", "motors", "motor", "garage", "tyre", "tyres", "tyre house",
                         "puncture", "car wash", "spares", "auto parts", "workshop", "service centre", "service center"],
        "parking toll": ["parking", "fastag", "toll", "toll plaza"],

        // Health
        "pharmacy": ["medical", "medicals", "medicos", "medicine", "medicines", "chemist", "chemists", "pharmacy",
                     "pharma", "pharmacist", "drug", "drugs", "druggist", "dawa", "dawakhana", "medical hall",
                     "medical store", "medical stores", "medical agency", "netmeds", "pharmeasy", "apollo pharmacy"],
        "clinic": ["hospital", "hospitals", "clinic", "clinics", "health care", "healthcare", "diagnostic",
                   "diagnostics", "pathology", "dental", "dentist", "doctor", "nursing home", "physiotherapy"],

        // Groceries and shops
        "grocery": ["grocery", "groceries", "general store", "general stores", "kirana", "provision", "provisions",
                    "provision store", "daily need", "daily needs", "daily need store", "supermarket", "super market",
                    "dmart", "bigbasket", "big basket", "reliance fresh", "vegetable", "vegetables", "sabzi", "fruit",
                    "fruits", "fruit shop", "atta", "chakki", "spices", "dry fruits", "karyana"],
        "dairy": ["milk", "dairy", "doodh", "amul", "milk products", "milk product", "milk centre", "milk booth"],
        "quick commerce": ["blinkit", "blink", "zepto", "instamart", "bbnow", "swiggy instamart"],
        "department store": ["megamart", "mega mart", "hypermarket", "vishal mega mart", "reliance smart", "spencers",
                             "departmental store", "department store", "mall", "bazaar", "bazar"],
        "apparel": ["westside", "trent", "zudio", "garments", "garment", "clothing", "clothes", "cloth house", "fashion",
                    "fashions", "boutique", "tailor", "tailors", "textile", "textiles", "vastralaya", "saree", "sarees",
                    "footwear", "shoes", "shoe", "bata", "lifestyle", "pantaloons", "hosiery", "collection",
                    "collections", "readymade", "cloth"],
        "online shopping": ["amazon", "flipkart", "myntra", "meesho", "ajio", "nykaa", "snapdeal"],
        "electronics": ["electronics", "electronic", "electricals", "electrical", "mobiles", "mobile shop",
                        "computers", "computer", "croma", "digital"],
        "hardware": ["hardware", "sanitary", "paints", "paint", "building material", "cement", "steel", "timber",
                     "plywood", "glass house", "tiles"],
        "trader": ["trading", "traders", "trader", "trading co", "trading company", "enterprises", "enterprise",
                   "agencies", "agency", "industries", "industry", "suppliers", "supplier", "distributors",
                   "wholesale", "merchants", "sales"],
        "shop": ["store", "stores", "shop", "shoppe", "emporium", "corner", "kiosk", "outlet", "depot", "centre",
                 "center", "mart"],

        // Food
        "eatery": ["restaurant", "restro", "resto", "cafe", "dhaba", "hotel", "fast food", "fastfood", "food corner",
                   "food court", "bakery", "bakers", "bakes", "cake", "cakes", "sweets", "sweet", "sweet shop",
                   "mithai", "halwai", "vada pav", "vada", "pav", "pizza", "burger", "chai", "tea", "tea stall",
                   "coffee", "juice", "juices", "kitchen", "canteen", "bhojnalaya", "caterer", "caterers", "puffs",
                   "momos", "biryani", "chinese", "snacks", "icecream", "ice cream", "dosa", "chaat", "kulfi",
                   "lassi", "paratha", "rasoi", "food", "foods", "eatery", "bistro", "dominos", "mcdonalds", "kfc",
                   "haldiram", "haldirams", "bikanervala", "subway", "starbucks"],
        "food delivery": ["zomato", "swiggy", "eatsure", "magicpin"],

        // Bills
        "telecom": ["jio", "airtel", "vodafone", "bsnl", "postpaid", "prepaid", "recharge", "broadband", "fiber",
                    "fibre", "tata play", "tatasky", "dth", "telecom", "mobile recharge"],
        "utilities": ["electricity", "bijli", "power", "water", "lpg", "indane", "bharatgas", "hp gas", "gas agency",
                      "municipal", "jpdcl", "kpdcl", "jkpdd", "bescom", "tneb", "msedcl", "piped gas"],
        "subscription": ["netflix", "hotstar", "spotify", "prime video", "youtube", "disney", "sonyliv", "zee",
                         "apple", "google play", "icloud", "subscription"],

        // Travel
        "long travel": ["railway", "railways", "irctc", "rail", "train", "airline", "airlines", "airways", "indigo",
                        "makemytrip", "yatra", "redbus", "goibibo", "travels", "travel", "tours", "tour",
                        "road transport", "transport", "roadways", "bus stand", "airport", "cleartrip", "ixigo"],
        "local transport": ["uber", "ola", "rapido", "taxi", "cab", "cabs", "metro", "auto rickshaw", "rickshaw",
                            "namma yatri", "bluesmart"],
        "stay": ["resort", "resorts", "guest house", "homestay", "lodge", "inn", "oyo", "hostel", "hotels"],

        // Money
        "bank": ["bank", "payments bank", "banking", "finance", "finserv", "financial", "capital", "credit",
                 "loan", "loans", "emi", "card", "cards", "cards and payment", "nbfc"],
        "investment": ["mutual fund", "mutual", "fund", "nps", "pfrda", "sip", "securities", "zerodha", "groww",
                       "upstox", "broking", "demat", "stocks", "investments", "investment"],
        "insurance": ["insurance", "lic", "assurance", "policy", "life insurance"],
        "tax government": ["income tax", "gst", "tax", "challan", "government", "govt", "passport", "rto",
                           "court", "nagar nigam"],

        // Other
        "religious": ["mandir", "temple", "gurudwara", "gurdwara", "church", "masjid", "dargah", "shrine",
                      "shrine board", "devasthanam", "ashram", "pooja", "puja", "seva", "trust", "foundation",
                      "daan", "donation", "charity", "charitable", "ngo"],
        "entertainment": ["cinema", "cinemas", "pvr", "inox", "bookmyshow", "movies", "multiplex", "gaming",
                          "club", "park", "amusement", "events"],
        "education": ["school", "college", "academy", "institute", "coaching", "tuition", "classes", "university",
                      "books", "book", "book depot", "stationery", "stationers", "library", "education"],
        "personal care": ["salon", "saloon", "parlour", "parlor", "beauty", "spa", "barber", "hair", "unisex",
                          "cosmetics", "grooming"],
        "fitness": ["gym", "fitness", "yoga", "sports", "cult"],
        "pets": ["pet", "pets", "veterinary", "vet"],
    ]

    /// Concept → broader concept. Related concepts share a parent, so a label on one also nudges the others.
    static let parents: [String: String] = [
        "fuel": "vehicle", "vehicle care": "vehicle", "parking toll": "vehicle",
        "pharmacy": "health", "clinic": "health", "fitness": "health",
        "grocery": "groceries", "dairy": "groceries", "quick commerce": "groceries",
        "department store": "shopping", "apparel": "shopping", "online shopping": "shopping",
        "electronics": "shopping", "hardware": "shopping", "shop": "shopping", "trader": "shopping",
        "eatery": "food", "food delivery": "food",
        "telecom": "bills", "utilities": "bills", "subscription": "bills",
        "long travel": "travel", "local transport": "travel", "stay": "travel",
        "bank": "money", "investment": "money", "insurance": "money", "tax government": "money",
        "religious": "giving", "person": "people", "account transfer": "people",
    ]

    /// Common Indian given names and surnames. A name with no business word means a payment to a person.
    static let names: Set<String> = [
        "kumar", "kumari", "singh", "kaur", "sharma", "gupta", "verma", "varma", "yadav", "raina", "kaul", "koul",
        "bhat", "pandit", "sood", "saini", "handa", "mehta", "shah", "patel", "khan", "beg", "baig", "ali", "ahmed",
        "ahmad", "sheikh", "shaikh", "mir", "dar", "lone", "wani", "devi", "rani", "bala", "lal", "chand", "nath",
        "ram", "raj", "prasad", "das", "rao", "reddy", "nair", "iyer", "joshi", "mishra", "tiwari", "pandey",
        "dubey", "chauhan", "thakur", "rajput", "rathore", "jain", "agarwal", "aggarwal", "bansal", "goel", "garg",
        "mittal", "malhotra", "kapoor", "khanna", "arora", "chopra", "bhatia", "sethi", "gopal", "rohit",
        "rahul", "amit", "sumit", "sunil", "anil", "vijay", "ajay", "sanjay", "sanjeev", "rajesh", "ramesh",
        "suresh", "mahesh", "mukesh", "rakesh", "dinesh", "naresh", "vikas", "vishal", "deepak", "manoj", "pankaj",
        "ashok", "arun", "ravi", "raju", "sonu", "monu", "pradeep", "sandeep", "kuldeep", "gurpreet", "harpreet",
        "jaspreet", "manpreet", "pramod", "vinod", "surjeet", "surinder", "rajinder", "jatinder", "narinder",
        "mohinder", "parkash", "prakash", "renu", "priya", "pooja", "neha", "anita", "sunita",
        "kavita", "geeta", "seema", "arti", "aarti", "krishan", "krishna", "shiv", "shivam", "shyam", "mohan",
        "sohan", "narayan", "jagdish", "dharam", "rajiv",
        "rajeev", "sanjiv", "abhishek", "aditya", "akash", "aman", "ankit", "ankur", "anuj", "arjun", "ashish",
        "gaurav", "harish", "hemant", "jitender", "karan", "lalit", "manish", "mohit", "naveen", "neeraj", "nitin",
        "pawan", "puneet", "rajan", "ritesh", "sachin", "sahil", "satish", "saurabh", "shubham", "sudhir", "tarun",
        "varun", "vikram", "vinay", "vivek", "yogesh", "anand", "om", "hari", "prabhu", "raghu", "bhushan",
        "kishore", "kishor", "anjali", "sapna", "meena", "kamla", "usha", "asha", "rekha", "shobha", "nisha",
        "ritu", "deepika", "jyoti", "suman", "sushma", "sangeeta", "mamta", "poonam", "rubina", "farooq", "imran",
        "irfan", "javed", "rafiq", "rashid", "riyaz", "shabir", "tariq", "yousuf", "zahoor", "mushtaq", "bashir",
        "nazir", "showkat", "altaf", "aijaz", "manzoor", "gulzar", "mohammad", "mohd", "mohammed", "abdul",
        "mahendra", "mahinder", "jitendra", "surender", "virender", "ravinder", "baldev",
        "gurdeep", "sukhdev", "hans", "amar", "kashmiri", "dogra", "bali",
    ]

    /// Words that help split merged names but carry no meaning of their own.
    static let vocabulary: Set<String> = [
        "unit", "new", "sons", "brothers", "brother", "bros", "and", "the", "of", "india", "national", "royal",
        "shree", "shri", "sri", "jai", "sai", "maa", "mata", "durga", "balaji", "ganesh", "laxmi", "lakshmi",
        "krishna", "hanuman", "bhagwati", "vaishno", "jagdamba", "bharat", "hindustan", "punjabi",
        "punjab", "jammu", "kashmir", "delhi", "city", "family", "point", "house", "world", "zone", "plaza",
        "palace", "galaxy", "super", "best", "top", "fresh", "pure", "happy", "fast", "quick",
        "smart", "pay", "payment", "payments", "fetch", "online", "services", "service", "solutions", "systems",
        "commerce", "retail", "ventures", "global", "international", "group", "products", "product", "company",
        "corporation", "limited", "private", "station", "kendra", "bhandar", "bhawan", "bhavan", "niwas",
        "westside", "megha", "milan",
        "sagar", "mahal", "darbar", "dham", "nagar", "chowk", "gate", "road", "market", "complex", "tower",
    ]

    /// Dropped from tokens and from the merchant key: company suffixes and payment gateways (they name
    /// whoever processed the payment, not the merchant).
    static let noise: Set<String> = [
        "limited", "ltd", "pvt", "private", "inc", "llp", "cybs", "razorpay", "rzp", "payu", "billdesk", "ccavenue",
        "cashfree", "pinelabs", "juspay", "upi", "pos", "vpa", "ecom", "www", "com", "in", "co", "mr", "mrs", "ms",
        "smt",
    ]

    /// Dropped from the end of the merchant key when other words remain: "Indian Railways Services" is
    /// "Indian Railways".
    static let trailingGeneric: Set<String> = [
        "services", "service", "india", "company", "and", "the", "of",
    ]

    /// Other spellings of one merchant.
    static let aliases: [String: String] = ["blink": "blinkit", "indianoil": "indian oil", "fastfood": "fast food"]

    /// Three-letter words that may be cut out of a merged name. Other short words are only used when they
    /// stand alone, so "tea" is not found inside "steam".
    static let shortWords: Set<String> = [
        "pav", "jai", "sai", "maa", "jio", "ola",
    ]

    // MARK: Derived

    /// Phrase (space-separated words) → concept.
    static let phraseConcept: [String: String] = {
        var result: [String: String] = [:]
        for (concept, phrases) in concepts {
            for phrase in phrases { result[phrase] = concept }
        }
        return result
    }()

    /// The longest phrase, in words.
    static let longestPhrase: Int = phraseConcept.keys.map { $0.split(separator: " ").count }.max() ?? 1

    /// Every word the splitter knows.
    static let dictionary: Set<String> = {
        var words = vocabulary.union(names).union(noise)
        for phrase in phraseConcept.keys {
            for word in phrase.split(separator: " ") { words.insert(String(word)) }
        }
        for (alias, target) in aliases {
            words.insert(alias)
            for word in target.split(separator: " ") { words.insert(String(word)) }
        }
        return words
    }()

    /// Words long enough to complete a truncated last word, shortest first.
    static let completions: [String] = dictionary.filter { $0.count >= 4 }.sorted {
        $0.count != $1.count ? $0.count < $1.count : $0 < $1
    }
}
