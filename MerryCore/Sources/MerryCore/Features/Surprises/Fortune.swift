/// What the cooled metal of the Bleigießen looks like, and what that means for the new year.
public enum Fortune: CaseIterable, Sendable {
    case snail, duck, ship, heart, key, crown, fish, pig, potato, cat
    case star, moon, umbrella, teapot, sock, whale, snowman, horseshoe, hedgehog, lightBulb

    public var name: String {
        switch self {
        case .snail: "A snail"
        case .duck: "A duck"
        case .ship: "A ship"
        case .heart: "A heart"
        case .key: "A key"
        case .crown: "A crown"
        case .fish: "A fish"
        case .pig: "A pig"
        case .potato: "A potato"
        case .cat: "A cat"
        case .star: "A star"
        case .moon: "A moon"
        case .umbrella: "An umbrella"
        case .teapot: "A teapot"
        case .sock: "A sock"
        case .whale: "A whale"
        case .snowman: "A snowman"
        case .horseshoe: "A horseshoe"
        case .hedgehog: "A hedgehog"
        case .lightBulb: "A light bulb"
        }
    }

    public var meaning: String {
        switch self {
        case .snail: "Good things are on their way. Slowly."
        case .duck: "Explain your problem to it. It will solve itself."
        case .ship: "A long journey is ahead. Bring snacks."
        case .heart: "Love is near. It wants to go for a walk."
        case .key: "You will find what you lost. In the other coat."
        case .crown: "A big promotion is coming. Everything half price."
        case .fish: "Something smells. Look behind the fridge."
        case .pig: "Pure luck. You did nothing to deserve it."
        case .potato: "The oracle has no idea either."
        case .cat: "Somebody you love will ignore you."
        case .star: "Your time to shine. Please not before nine."
        case .moon: "You will sleep well. Not tonight, though."
        case .umbrella: "You will be prepared. It won't rain."
        case .teapot: "Wait and drink tea. The rest sorts itself out."
        case .sock: "Its partner is still out there."
        case .whale: "Something big is coming. It's friendly."
        case .snowman: "Someone cool is coming. He can't stay long."
        case .horseshoe: "Luck will find you. A horse is looking for its shoe."
        case .hedgehog: "Someone wants a hug. Be careful."
        case .lightBulb: "A bright idea is coming. Write it down this time."
        }
    }
}
