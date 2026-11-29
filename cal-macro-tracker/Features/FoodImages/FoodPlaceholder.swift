import Foundation

/// The tile a food row shows when it has no photo: an emoji for the first recognizable word in the name.
enum FoodPlaceholder: Equatable {
    case emoji(String)
    case symbol(String)

    static let mealTile = FoodPlaceholder.emoji("🍽️")
    static let fallbackTile = FoodPlaceholder.symbol("fork.knife")

    static func resolve(name: String, isMeal: Bool = false) -> FoodPlaceholder {
        if isMeal { return mealTile }

        for token in FoodItemSearchQuery.tokenize(name) {
            if let emoji = emojiByWord[token] ?? emojiByWord[FoodItemLocalSearch.singularize(token)] {
                return .emoji(emoji)
            }
        }
        return fallbackTile
    }

    private static let emojiByWord: [String: String] = [
        "apple": "🍎", "banana": "🍌", "orange": "🍊", "lemon": "🍋", "lime": "🍋", "grape": "🍇", "strawberry": "🍓",
        "blueberry": "🫐", "cherry": "🍒", "peach": "🍑", "pear": "🍐", "pineapple": "🍍", "mango": "🥭",
        "watermelon": "🍉", "melon": "🍈", "kiwi": "🥝", "coconut": "🥥", "avocado": "🥑", "tomato": "🍅",
        "potato": "🥔", "fry": "🍟", "carrot": "🥕", "corn": "🌽", "pepper": "🫑", "cucumber": "🥒", "broccoli": "🥦",
        "lettuce": "🥬", "spinach": "🥬", "salad": "🥗", "garlic": "🧄", "onion": "🧅", "mushroom": "🍄", "bean": "🫘",
        "pea": "🫛", "olive": "🫒", "peanut": "🥜", "almond": "🥜", "nut": "🥜", "chestnut": "🌰", "bread": "🍞",
        "toast": "🍞", "bagel": "🥯", "croissant": "🥐", "baguette": "🥖", "pretzel": "🥨", "pancake": "🥞",
        "waffle": "🧇", "cheese": "🧀", "egg": "🥚", "bacon": "🥓", "steak": "🥩", "beef": "🥩", "pork": "🥩",
        "ham": "🥩", "chicken": "🍗", "turkey": "🍗", "wing": "🍗", "sausage": "🌭", "hotdog": "🌭", "burger": "🍔",
        "hamburger": "🍔", "pizza": "🍕", "sandwich": "🥪", "taco": "🌮", "burrito": "🌯", "wrap": "🌯",
        "falafel": "🧆", "noodle": "🍜", "ramen": "🍜", "pasta": "🍝", "spaghetti": "🍝", "rice": "🍚", "sushi": "🍣",
        "fish": "🐟", "salmon": "🐟", "tuna": "🐟", "shrimp": "🍤", "curry": "🍛", "soup": "🍲", "stew": "🍲",
        "oat": "🥣", "oatmeal": "🥣", "cereal": "🥣", "granola": "🥣", "yogurt": "🥛", "yoghurt": "🥛", "milk": "🥛",
        "butter": "🧈", "honey": "🍯", "jam": "🍓", "chocolate": "🍫", "candy": "🍬", "lollipop": "🍭", "cookie": "🍪",
        "biscuit": "🍪", "cracker": "🍘", "cake": "🍰", "cupcake": "🧁", "pie": "🥧", "donut": "🍩", "doughnut": "🍩",
        "icecream": "🍨", "ice": "🍨", "popcorn": "🍿", "chip": "🥔", "coffee": "☕", "tea": "🍵", "juice": "🧃",
        "water": "💧", "soda": "🥤", "cola": "🥤", "smoothie": "🥤", "beer": "🍺", "wine": "🍷", "protein": "💪",
        "bar": "🍫", "shake": "🥤", "sauce": "🥫", "ketchup": "🥫", "mayonnaise": "🥫", "salt": "🧂", "tofu": "🥡",
        "hummus": "🥙", "cottage": "🧀"
    ]
}
