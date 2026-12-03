import Foundation

/// Realistic demo content so a new scrapbook doesn't feel empty.
///
/// Everyone except the signed-in user is a **sample profile** (`isSampleProfile = true`).
/// They live only on this device; following, inviting or commenting on them never reaches
/// a real person. The UI labels them as samples.
@MainActor
enum SampleData {
    static let defaultMe = User(username: "you", displayName: "Alex Rivera",
                                biography: "Collecting moments, not things.",
                                interests: [.travel, .food, .adventure, .relationships])

    // Stable IDs make previews and tests deterministic.
    static let maya  = User(id: UUID(uuidString: "00000000-0000-0000-0000-00000000A001")!, username: "mayawanders", displayName: "Maya Chen", biography: "Slow travel, fast coffee. Always planning the next trip.", interests: [.travel, .food, .creativity], location: "Brooklyn, NY", isSampleProfile: true, createdAt: days(-700))
    static let theo  = User(id: UUID(uuidString: "00000000-0000-0000-0000-00000000A002")!, username: "theo.outdoors", displayName: "Theo Alvarez", biography: "Trail runner. National parks collector — 31 of 63.", interests: [.nature, .fitness, .adventure], location: "Denver, CO", isSampleProfile: true, createdAt: days(-640))
    static let priya = User(id: UUID(uuidString: "00000000-0000-0000-0000-00000000A003")!, username: "priyaeats", displayName: "Priya Raman", biography: "Eating my way around the world, one market at a time.", interests: [.food, .travel, .culture], location: "Chicago, IL", isSampleProfile: true, createdAt: days(-580))
    static let jonah = User(id: UUID(uuidString: "00000000-0000-0000-0000-00000000A004")!, username: "jonahbrooks", displayName: "Jonah Brooks", biography: "Learning one new thing every month.", interests: [.growth, .creativity], location: "Portland, OR", isSampleProfile: true, createdAt: days(-500))
    static let lena  = User(id: UUID(uuidString: "00000000-0000-0000-0000-00000000A005")!, username: "lena.films", displayName: "Lena Fischer", biography: "35mm, always. Documenting small, quiet moments.", interests: [.creativity, .travel, .culture], location: "Berlin", isSampleProfile: true, createdAt: days(-420))
    static let sam   = User(id: UUID(uuidString: "00000000-0000-0000-0000-00000000A006")!, username: "samruns", displayName: "Sam Okafor", biography: "Chasing all six marathon majors.", interests: [.fitness, .travel, .wellness], location: "London", isSampleProfile: true, createdAt: days(-380))

    static var friends: [User] { [maya, theo, priya, jonah, lena, sam] }

    static func days(_ n: Int, hour: Int = 12) -> Date {
        let base = Calendar.current.date(byAdding: .day, value: n, to: .now) ?? .now
        return Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: base) ?? base
    }

    /// Inserts sample people, lists, experiences, memories, comments, events and activity.
    static func seed(into store: LocalStore, me: User) throws {
        let ctx = store.context
        var me = me
        let following = [maya.id, theo.id, priya.id, jonah.id]
        me.following = following
        me.followers = [maya.id, theo.id, priya.id, lena.id]

        var people = friends
        for i in people.indices {
            if following.contains(people[i].id) { people[i].followers.append(me.id) }
            if me.followers.contains(people[i].id) { people[i].following.append(me.id) }
        }
        ctx.insert(UserEntity(me))
        people.forEach { ctx.insert(UserEntity($0)) }

        var sort = 0
        func list(_ title: String, _ desc: String, _ cat: ExperienceCategory, owner: UUID, _ vis: Visibility,
                  created: Int, members: [(UUID, ListRole)] = []) -> BucketList {
            let l = BucketList(title: title, description: desc, category: cat, ownerID: owner, visibility: vis,
                               sortIndex: sort, createdAt: days(created), updatedAt: days(created / 3))
            sort += 1
            ctx.insert(BucketListEntity(l))
            ctx.insert(ListMemberEntity(ListMember(bucketListID: l.id, userID: owner, role: .owner, joinedAt: days(created))))
            for (uid, role) in members {
                ctx.insert(ListMemberEntity(ListMember(bucketListID: l.id, userID: uid, role: role, joinedAt: days(created + 4))))
            }
            return l
        }

        @discardableResult
        func exp(_ l: BucketList, _ title: String, _ desc: String = "", _ cat: ExperienceCategory? = nil,
                 place: String = "", _ lat: Double? = nil, _ lon: Double? = nil, target: Int? = nil,
                 budget: Decimal? = nil, done: Int? = nil, by: UUID? = nil, with: [UUID] = []) -> Experience {
            let e = Experience(bucketListID: l.id, creatorID: by ?? l.ownerID, title: title, description: desc,
                               category: cat ?? l.category, locationName: place, latitude: lat, longitude: lon,
                               targetDate: target.map { days($0, hour: 10) }, estimatedBudget: budget,
                               participantIDs: with, isCompleted: done != nil,
                               createdAt: days((done ?? target ?? 0) - 200), completedAt: done.map { days($0) })
            ctx.insert(ExperienceEntity(e))
            return e
        }

        @discardableResult
        func memory(_ e: Experience, _ journal: String, captions: [String], tagged: [UUID] = [],
                    vis: Visibility = .friends, author: UUID? = nil) -> Memory {
            let m = Memory(experienceID: e.id, authorID: author ?? me.id, title: e.title, journalEntry: journal,
                           completionDate: e.completedAt ?? .now, locationName: e.locationName,
                           latitude: e.latitude, longitude: e.longitude, taggedUserIDs: tagged,
                           category: e.category, visibility: vis, createdAt: e.completedAt ?? .now)
            ctx.insert(MemoryEntity(m))
            for (i, c) in captions.enumerated() {
                ctx.insert(MediaEntity(Media(memoryID: m.id, caption: c, sortOrder: i)))
            }
            return m
        }

        func comment(_ who: UUID, _ type: ParentType, _ id: UUID, _ text: String, _ d: Int) {
            ctx.insert(CommentEntity(Comment(authorID: who, parentType: type, parentID: id, content: text, createdAt: days(d))))
        }
        func react(_ who: UUID, _ id: UUID, _ type: ReactionType) {
            ctx.insert(ReactionEntity(Reaction(userID: who, parentType: .memory, parentID: id, reactionType: type)))
        }
        func activity(_ who: UUID, _ kind: ActivityItem.Kind, _ text: String, list: UUID? = nil,
                      exp: UUID? = nil, mem: UUID? = nil, _ d: Int, hour: Int = 12) {
            ctx.insert(ActivityEntity(ActivityItem(actorID: who, kind: kind, summary: text, bucketListID: list,
                                                   experienceID: exp, memoryID: mem, createdAt: days(d, hour: hour))))
        }

        // MARK: My lists
        let travel = list("My Travel Bucket List", "Places I want to feel, not just see.", .travel, owner: me.id, .public, created: -400)
        let kyoto = exp(travel, "See the cherry blossoms in Kyoto", "Walk the Philosopher's Path at golden hour during peak bloom.", place: "Kyoto, Japan", 35.0270, 135.7948, target: 128, budget: 3200)
        let aurora = exp(travel, "See the northern lights", "Somewhere far north, somewhere dark.", .nature, place: "Tromsø, Norway", 69.6492, 18.9553, done: -290, with: [maya.id])
        let lisbon = exp(travel, "Ride Tram 28 through Lisbon", "Rattle up to Alfama and get a little lost.", place: "Lisbon, Portugal", 38.7139, -9.1334, done: -170)
        exp(travel, "Hike the W Trek in Patagonia", "Five days, three valleys, Torres at sunrise.", .adventure, place: "Torres del Paine, Chile", -50.9423, -73.4068, target: 340, budget: 4500)
        exp(travel, "Take the night train from Vienna to Venice", "", place: "Vienna, Austria", 48.2082, 16.3738)

        let friendsList = list("Things to Do With Friends", "Excuses to get everyone in the same room.", .relationships, owner: me.id, .friends, created: -300,
                               members: [(theo.id, .editor), (priya.id, .editor), (jonah.id, .viewer)])
        let dinner = exp(friendsList, "Host a long-table dinner", "Everyone brings a dish with a story behind it.", .food, place: "Brooklyn, NY", 40.6782, -73.9442, done: -40, with: [theo.id, priya.id, jonah.id])
        let cabin = exp(friendsList, "Weekend cabin trip", "Board games, a fireplace, no Wi-Fi.", .nature, place: "Catskills, NY", 42.0910, -74.3260, target: 45, budget: 600, by: theo.id, with: [theo.id, priya.id])
        exp(friendsList, "Karaoke night in a private booth", "", .culture, by: priya.id)
        exp(friendsList, "Beat an escape room in under 45 minutes", "", .adventure, target: 21, by: jonah.id)

        let couples = list("Couples Bucket List", "Little and big adventures, together.", .relationships, owner: me.id, .private, created: -260,
                           members: [(maya.id, .editor)])
        let firstDate = exp(couples, "Recreate our first date", "Same bench, same tacos, new stories.", place: "Brooklyn Bridge Park", 40.7003, -73.9967, done: -115, with: [maya.id])
        let pottery = exp(couples, "Take a pottery class together", "Make a pair of slightly wonky mugs.", .creativity, place: "Greenpoint, Brooklyn", 40.7290, -73.9545, target: 11, budget: 140, with: [maya.id])
        exp(couples, "Dance in the rain", "", by: maya.id, with: [maya.id])
        exp(couples, "Ride a hot-air balloon at sunrise", "Cappadocia, early, with too many layers on.", .travel, place: "Göreme, Türkiye", 38.6431, 34.8289, budget: 450)

        let goals = list("2027 Goals", "A year of small, brave things.", .growth, owner: me.id, .private, created: -60)
        let halfMarathon = exp(goals, "Run a half marathon", "Train for 12 weeks. Finish smiling.", .fitness, place: "Brooklyn Half", 40.6602, -73.9690, target: 160, budget: 95)
        exp(goals, "Read 30 books", "")
        exp(goals, "Hold a 10-minute conversation in Spanish", "")
        let film = exp(goals, "Shoot a whole roll of film", "36 frames, no previews.", .creativity, place: "Hudson Valley, NY", 41.7004, -73.9210, done: -140)

        let food = list("Food Experiences", "Meals worth travelling for.", .food, owner: me.id, .public, created: -500)
        let pasta = exp(food, "Take a pasta-making class in Tuscany", "Hand-rolled pici with a real nonna.", place: "Siena, Italy", 43.3188, 11.3308, done: -430)
        exp(food, "Eat at a Singapore hawker centre", "", .food, place: "Singapore", 1.2806, 103.8448, budget: 40)
        exp(food, "Splurge on an omakase dinner", "", target: 75, budget: 250)
        let sourdough = exp(food, "Bake a loaf of sourdough from scratch", "Name the starter. Keep it alive.", done: -210)

        // MARK: Memories
        let mAurora = memory(aurora, "We waited four nights for clear skies. On the last one, just after midnight, the sky started moving — pale green at first, then ribbons of violet. Maya was crying, I was laughing, and neither of us could feel our toes.\n\nI didn't expect it to be so quiet.", captions: ["4 nights of waiting", "-18°C and worth it", "Maya, mid-gasp"], tagged: [maya.id])
        let mLisbon = memory(lisbon, "Tram 28 at 8am, before the crowds. Pastéis de nata still warm. We got off at the wrong stop and found the best viewpoint by accident.", captions: ["Miradouro de Santa Luzia", "Breakfast, twice"], vis: .public)
        let mDinner = memory(dinner, "Twelve people, one very long table, and a dish from everyone's childhood. Priya's dal, Theo's grandmother's empanadas, Jonah's slightly burnt focaccia. We stayed until 2am.", captions: ["The table", "Theo's empanadas", "Still here at 2am"], tagged: [theo.id, priya.id, jonah.id])
        let mFirst = memory(firstDate, "Three years later, same bench. The taco truck moved two blocks over but we found it. We wrote down the things we want to do before year four.", captions: ["Same bench", "The new list"], tagged: [maya.id], vis: .private)
        memory(film, "Shot all 36 frames on a single fall afternoon. Got 29 back that were usable and 3 that I love.", captions: ["Frame 12", "Frame 31"])
        let mPasta = memory(pasta, "Nonna Lucia laughed at my first attempt and then showed me how to roll pici properly — with the palms, not the fingers. Lunch was the pasta we made, with too much pecorino.", captions: ["Pici, attempt #3", "Nonna Lucia's kitchen", "Lunch"], vis: .public)
        memory(sourdough, "Starter's name is Doughlores. First loaf was a brick. Third loaf had an ear!", captions: ["Loaf #3"])

        // MARK: Sample people's public lists (Discover)
        let lenaList = list("A Film Photographer's Wishlist", "Places with light worth waiting for.", .creativity, owner: lena.id, .public, created: -200)
        exp(lenaList, "Shoot the blue hour in Lisbon", "", .travel, place: "Lisbon, Portugal", 38.7223, -9.1393)
        exp(lenaList, "Develop a roll of film at home", "")
        let lenaDone = exp(lenaList, "Photograph the salt flats", "", .travel, place: "Salar de Uyuni, Bolivia", -20.1338, -67.4891, done: -90)
        memory(lenaDone, "The sky and ground became the same thing. Shot three rolls in an hour.", captions: ["Mirror", "Endless"], vis: .public, author: lena.id)

        let samList = list("Every Marathon Major", "Six cities, 157 miles.", .fitness, owner: sam.id, .public, created: -350)
        exp(samList, "Run the Berlin Marathon", "", place: "Berlin, Germany", 52.5163, 13.3777, done: -60)
        exp(samList, "Run the Tokyo Marathon", "", place: "Tokyo, Japan", 35.6895, 139.6917, target: 90)
        exp(samList, "Run the Boston Marathon", "", place: "Boston, MA", 42.3601, -71.0589)

        let priyaList = list("Street Food of Asia", "Markets, stalls and plastic stools.", .food, owner: priya.id, .public, created: -280)
        exp(priyaList, "Night market crawl in Taipei", "", place: "Taipei, Taiwan", 25.0330, 121.5654)
        exp(priyaList, "Pho for breakfast in Hanoi", "", place: "Hanoi, Vietnam", 21.0285, 105.8542, done: -150)
        exp(priyaList, "Hawker centre tour in Singapore", "", place: "Singapore", 1.2806, 103.8448)

        let theoList = list("National Parks Passport", "Every stamp, every trail.", .nature, owner: theo.id, .public, created: -600)
        exp(theoList, "Sunrise at Mesa Arch", "", place: "Canyonlands, UT", 38.3891, -109.8681, done: -20)
        exp(theoList, "Climb Half Dome", "", .adventure, place: "Yosemite, CA", 37.7459, -119.5332, target: 200)
        exp(theoList, "Kayak Glacier Bay", "", .adventure, place: "Glacier Bay, AK", 58.6658, -136.9002)

        // MARK: Social
        comment(maya.id, .memory, mAurora.id, "Still can't believe we saw it on the last night 🥹", -288)
        comment(theo.id, .memory, mAurora.id, "Adding this to my list immediately.", -280)
        comment(priya.id, .memory, mDinner.id, "Already planning round two. I'm bringing biryani.", -39)
        comment(jonah.id, .memory, mDinner.id, "The focaccia was *rustic*, thank you.", -38)
        comment(lena.id, .memory, mLisbon.id, "That viewpoint at 8am is magic.", -160)
        comment(priya.id, .memory, mPasta.id, "Pici is the best pasta. This is not a debate.", -420)
        comment(maya.id, .experience, pottery.id, "Booked us for the 7pm class!", -3)
        react(maya.id, mAurora.id, .love); react(theo.id, mAurora.id, .wow); react(priya.id, mAurora.id, .inspired)
        react(priya.id, mDinner.id, .celebrate); react(theo.id, mDinner.id, .love)
        react(maya.id, mFirst.id, .love); react(lena.id, mLisbon.id, .inspired)

        activity(maya.id, .commented, "commented on “Take a pottery class together”", list: couples.id, exp: pottery.id, -3, hour: 18)
        activity(maya.id, .addedExperience, "added “Dance in the rain” to Couples Bucket List", list: couples.id, -2, hour: 21)
        activity(theo.id, .completedExperience, "checked off “Sunrise at Mesa Arch”", list: theoList.id, -20, hour: 7)
        activity(theo.id, .addedExperience, "suggested “Weekend cabin trip” in Things to Do With Friends", list: friendsList.id, exp: cabin.id, -6)
        activity(priya.id, .commented, "commented on your long-table dinner", mem: mDinner.id, -39)
        activity(jonah.id, .addedExperience, "added “Beat an escape room in under 45 minutes”", list: friendsList.id, -1, hour: 15)
        activity(priya.id, .completedExperience, "had pho for breakfast in Hanoi", list: priyaList.id, -150)

        // MARK: Events
        ctx.insert(EventEntity(ScheduledEvent(experienceID: pottery.id, startDate: days(11, hour: 19), endDate: days(11, hour: 21), reminderDate: days(10, hour: 9))))
        ctx.insert(EventEntity(ScheduledEvent(experienceID: cabin.id, startDate: days(45, hour: 16), endDate: days(47, hour: 12))))
        ctx.insert(EventEntity(ScheduledEvent(experienceID: halfMarathon.id, startDate: days(160, hour: 7))))
        ctx.insert(EventEntity(ScheduledEvent(experienceID: kyoto.id, startDate: days(128), endDate: days(138))))

        try store.commit()
    }
}
