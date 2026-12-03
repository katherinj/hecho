import Foundation

/// Curated, hand-written experience ideas. Used by the mock AI and Discover.
enum SuggestionCatalog {
    static let all: [ExperienceSuggestion] = [
        .init(title: "See the cherry blossoms in Kyoto", detail: "Walk the Philosopher's Path in early April.", category: .travel, locationName: "Kyoto, Japan", latitude: 35.0270, longitude: 135.7948),
        .init(title: "Take the night train across Europe", detail: "Fall asleep in one country, wake up in another.", category: .travel, locationName: "Vienna, Austria", latitude: 48.2082, longitude: 16.3738),
        .init(title: "Watch the sunrise over Cappadocia", detail: "Hot-air balloons drifting at first light.", category: .travel, locationName: "Göreme, Türkiye", latitude: 38.6431, longitude: 34.8289),
        .init(title: "Road trip the Pacific Coast Highway", detail: "Big Sur, slow mornings, no fixed plan.", category: .travel, locationName: "Big Sur, California", latitude: 36.2704, longitude: -121.8081),
        .init(title: "Go skydiving", detail: "Tandem jump, 13,000 feet, one deep breath.", category: .adventure),
        .init(title: "Learn to surf", detail: "A week of lessons and a lot of falling.", category: .adventure, locationName: "Ericeira, Portugal", latitude: 38.9631, longitude: -9.4153),
        .init(title: "Sleep under the stars in the desert", detail: "Find a dark-sky spot and stay up for the Milky Way.", category: .adventure, locationName: "Wadi Rum, Jordan", latitude: 29.5765, longitude: 35.4195),
        .init(title: "Take a pasta-making class", detail: "Learn hand-rolled pici from a nonna.", category: .food, locationName: "Siena, Italy", latitude: 43.3188, longitude: 11.3308),
        .init(title: "Eat at a hawker centre", detail: "Chicken rice, laksa, and a sugarcane juice.", category: .food, locationName: "Singapore", latitude: 1.2806, longitude: 103.8448),
        .init(title: "Host a long-table dinner", detail: "Everyone brings a dish with a story.", category: .food),
        .init(title: "Run a half marathon", detail: "Train for 12 weeks and cross that line.", category: .fitness),
        .init(title: "Hike to a glacier", detail: "Crampons, blue ice, and a thermos of cocoa.", category: .fitness, locationName: "Sólheimajökull, Iceland", latitude: 63.5297, longitude: -19.3700),
        .init(title: "Try a sunrise yoga class", detail: "Start the day slow and stretched.", category: .wellness),
        .init(title: "Write letters to future us", detail: "Seal them and pick an opening date.", category: .relationships),
        .init(title: "Recreate our first date", detail: "Same place, same order, new stories.", category: .relationships),
        .init(title: "Take a pottery class together", detail: "Throw a pair of slightly wonky mugs.", category: .creativity),
        .init(title: "Shoot a whole roll of film", detail: "36 frames, no previews, develop it after.", category: .creativity),
        .init(title: "Learn to say thank you in 10 languages", detail: "And actually use them.", category: .growth),
        .init(title: "Read a book in a day", detail: "Phone off, blanket on, one sitting.", category: .growth),
        .init(title: "See the northern lights", detail: "Chase clear skies in late winter.", category: .nature, locationName: "Tromsø, Norway", latitude: 69.6492, longitude: 18.9553),
        .init(title: "Visit every national park in a state", detail: "Collect the stamps along the way.", category: .nature, locationName: "Utah, USA", latitude: 38.5733, longitude: -109.5498),
        .init(title: "Go to an opera in its home city", detail: "Dress up, even if it's from the gods.", category: .culture, locationName: "Milan, Italy", latitude: 45.4674, longitude: 9.1895),
        .init(title: "Spend a whole day in one museum", detail: "No rushing — sketch your favourite piece.", category: .culture),
        .init(title: "Soak in a natural hot spring", detail: "Snow outside, steam rising.", category: .wellness, locationName: "Hakone, Japan", latitude: 35.2324, longitude: 139.1069),
    ]
}
