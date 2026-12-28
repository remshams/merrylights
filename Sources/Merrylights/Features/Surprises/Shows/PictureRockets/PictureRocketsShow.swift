import MerryCore
import SwiftUI

/// Rockets that burst into pictures. A pig eats the clover and falls in love with the heart. Then the new year comes in
/// digits, but the rocket with the last one goes "pfft" and falls down. The pig trots over and burps up some of the
/// clover's luck, and that sets the rocket on fire.
enum PictureRocketsShow: SurpriseShow {
    static let stills = [
        (name: "picture-rockets", time: 4.9), (name: "picture-rockets-heart", time: 7.9),
        (name: "picture-rockets-pfft", time: 12.9), (name: "picture-rockets-year", time: 18.2),
    ]
    static let isSky = true

    static func emblem(_ box: GraphicsContext) {
        box.fill(.box(2, 2, 60, 60, round: 14), with: .color(Color(hex: 0x1C2E5C)))
        for point in Path.heart(at: CGPoint(x: 32, y: 27), size: 0.2).evenPoints(26) {
            box.glow(at: point, radius: 4.5, color: digitColors[0], strength: 0.8)
            box.fill(.circle(point.x, point.y, 1.4), with: .color(Color(hex: 0xFF8FA0)))
        }
        box.ink(.curve([(26, 62), (30, 55), (32, 48)]), 2, Paint.gold)
    }

    // MARK: Moments

    /// When the pictures burst.
    private static let clover = Fireworks.rise
    private static let pig = 2.4
    private static let heart = 7.0
    private static let year = 11.0
    private static let lastDigit = 16.6

    private static let trots = (start: 3.15, end: 4.2)
    private static let bites = [4.5, 5.2, 5.9]
    /// How long the parts of a picture take to go in, no matter how many sparks they have.
    private static let bite = 0.24
    /// The stem goes in like a noodle.
    private static let slurps = 6.3
    private static let stemPause = 0.045
    /// It loves the heart so much that it eats it, too.
    private static let eatsHeart = 8.3

    /// The pig makes room for the year, sees the dud fall and trots over to it.
    private static let makesRoom = (start: 9.0, end: 9.9)
    private static let helps = (start: 12.5, end: 13.3)
    private static let burps = 13.8

    /// The dud reaches its highest point, falls and lies there. The clover sinks into it, and it catches fire.
    private static let fizzles = 11.4
    private static let lies = 12.8
    private static let isLucky = burps + 0.7
    private static let ignites = isLucky + 0.8
    /// Two ordinary rockets burst when the year is complete.
    private static let cheers = lastDigit + 1.2
    private static let yearSinks = 18.7
    /// One clover is left in the pig. It falls on the pig itself, and what helps a rocket to fly helps a pig, too.
    private static let hiccups = yearSinks + 1.55
    private static let isLuckyItself = hiccups + 1.3
    private static let takesOff = isLuckyItself + 0.9
    /// It is so far away that only a star is left of it. Then the heart comes back as well.
    private static let isGone = takesOff + 2.0
    private static let twinkles = 0.7
    /// While the star still shines, so both are one flare. Half a second later they would be two.
    private static let lastHeart = isGone + 0.35
    private static let lastHeartSinks = lastHeart + 0.6

    /// When light flares up in the sky. The sparks of all rockets together may do that at most twice a second.
    static let bursts = [clover, pig, heart, year, lastDigit, cheers, isGone, lastHeart]

    // MARK: Sky

    /// The pictures are made for a sky of 1600 by 900 points and stay together on a wider one.
    private struct Sky {
        let set: StageSet

        var unit: CGFloat { min(set.size.width / 1600, set.size.height / 900) }

        func place(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: set.size.width / 2 + (x - 800) * unit, y: set.size.height * 0.4 + (y - 360) * unit)
        }

        /// The same in a show that may run the other way.
        func storyPlace(_ x: CGFloat, _ y: CGFloat) -> CGPoint { place(set.isMirrored ? 1600 - x : x, y) }
    }

    static func addSky(_ set: StageSet, to batch: inout SpriteBatch) {
        let sky = Sky(set: set)
        // First, so that they burst behind the year.
        for (index, side) in [-1.0, 1].enumerated() {
            let rocket = Fireworks.Rocket(x: 0.5 + side * 0.42, seed: set.seed + index, scale: 0.65)
            Fireworks.add(rocket, age: set.time - cheers + Fireworks.rise, size: set.size, to: &batch)
        }
        addClover(sky, to: &batch)
        addHeart(sky, to: &batch)
        addYear(sky, to: &batch)
        if set.time < isGone { addPig(sky, to: &batch) } else { addFarewell(sky, to: &batch) }
        addLuck(sky, to: &batch)
    }

    /// A picture with the rocket that brings it.
    private static func add(
        _ strokes: [SparkPicture.Stroke], from bursts: Double, to sinks: Double, at center: CGPoint, grain: CGFloat = 1,
        _ sky: Sky,
        to batch: inout SpriteBatch
    ) {
        let time = sky.set.time
        Fireworks.climb(
            to: center, seed: Int(bursts), age: time - bursts + Fireworks.rise, size: sky.set.size, to: &batch)
        if time < bursts {
            let way = {
                Fireworks.climb(to: center, seed: Int(bursts), at: $0 - bursts + Fireworks.rise, size: sky.set.size)
            }
            addRocket(at: way(time), before: way(time - 0.05), unit: sky.unit * 1.1, to: &batch)
        }
        addRing(strokes.last?.color ?? .zero, at: center, bursts: bursts, reach: 190, sky, to: &batch)
        SparkPicture(strokes: strokes, bursts: bursts, sinks: sinks, grain: grain)
            .add(at: center, unit: sky.unit, time: time, to: &batch)
    }

    /// The sparks that don't draw. They fly out of a burst in all directions and go out at once.
    private static func addRing(
        _ color: SIMD4<Float>, at center: CGPoint, bursts: Double, reach: CGFloat, _ sky: Sky,
        to batch: inout SpriteBatch
    ) {
        let age = sky.set.time - bursts
        guard age > 0, age < 1 else { return }
        // Thin and dim, because they come on top of the light of the picture.
        let light = 0.5 * StageSet.ease(0, 0.1, at: age) * (1 - StageSet.ease(0.25, 1, at: age))
        func way(_ age: Double) -> Double { 1 - exp(-5 * max(0, age)) }
        for index in 0..<44 {
            let angle = Double(index) / 44 * 2 * .pi
            let far = reach * (index.isMultiple(of: 2) ? 1 : 0.76) * (0.92 + 0.16 * scatter(index, 747)) * sky.unit
            func place(_ way: Double) -> CGPoint {
                CGPoint(
                    x: center.x + cos(angle) * far * way,
                    y: center.y + sin(angle) * far * way + 40 * age * age * sky.unit)
            }
            batch.sprites.append(
                .streak(
                    from: place(way(age - 0.12)), through: place(way(age - 0.06)), to: place(way(age)),
                    thickness: 2.4 * sky.unit, color: index.isMultiple(of: 2) ? color : Paint.gold.components,
                    opacity: light))
        }
    }

    // MARK: The story

    private static let leafColor = Color(hex: 0x22C55E)
    private static let leaf = Path.heart(at: CGPoint(x: 0, y: -62), size: 0.56)
    private static let leafLine = SparkPicture.Stroke(leaf, sparks: 30, leafColor)
    private static let leafFilling = SparkPicture.Stroke(filling: leaf, step: 9, Color(hex: 0x86E5A6))

    private static func cloverPlace(_ sky: Sky) -> CGPoint { sky.storyPlace(480, 330) }

    private static func addClover(_ sky: Sky, to batch: inout SpriteBatch) {
        let mouth = pigMouth(sky)
        // The pig comes from the right, so the leaves on that side go first.
        let leaves = zip([0.25, 0.75, 1.25, 1.75], [bites[0], bites[1], bites[2], bites[1]]).flatMap { turn, meal in
            [leafFilling, leafLine].map { stroke in
                var part = stroke.turned(by: turn * .pi)
                part.meal = (meal - 0.1, bite / Double(part.points.count), mouth)
                return part
            }
        }
        var stem = SparkPicture.Stroke(
            .curve([(6, 8), (12, 60), (-8, 118), (-34, 146)]), sparks: 16, Color(hex: 0x15A34A))
        stem.meal = (slurps, stemPause, mouth)
        add(
            (leaves + [stem]).map { $0.scaled(by: 1.05, isMirrored: sky.set.isMirrored) }, from: clover,
            to: .infinity, at: cloverPlace(sky), sky, to: &batch)
    }

    /// Where the pig is, how large, and how it looks.
    private struct Stand {
        var place: CGPoint
        let scale: CGFloat
        /// 1 looks to the left and -1 to the right.
        let facing: CGFloat
        /// How far its nose is up while it flies.
        var tilt = 0.0

        /// A point of the pig, measured from its middle.
        func turned(_ point: CGPoint) -> CGPoint {
            CGPoint(x: point.x * facing, y: point.y).applying(.init(rotationAngle: tilt))
                .applying(.init(scaleX: scale, y: scale))
        }

        func spot(_ point: CGPoint, _ sky: Sky) -> CGPoint {
            let turned = turned(point)
            return CGPoint(x: place.x + turned.x * sky.unit, y: place.y + turned.y * sky.unit)
        }
    }

    private static func pigStand(_ sky: Sky) -> Stand {
        let time = sky.set.time
        let start: CGFloat = sky.set.isMirrored ? -1 : 1
        let story = sky.storyPlace(1130 - 315 * sky.set.ease(trots.start, trots.end), 350)
        let down = sky.set.ease(makesRoom.start, makesRoom.end)
        let over = sky.set.ease(helps.start, helps.end)
        var place = story.mixed(with: sky.place(535, pigFloor), by: down)
            .mixed(with: CGPoint(x: dudGoal(sky).x - 235 * sky.unit, y: sky.place(0, pigFloor).y), by: over)
        let hops =
            StageSet.ease(heart + 0.6, heart + 0.8, at: time)
            - StageSet.ease(eatsHeart - 0.4, eatsHeart - 0.2, at: time)
            + StageSet.ease(cheers, cheers + 0.2, at: time) - StageSet.ease(yearSinks - 0.3, yearSinks, at: time)
        // One hop in a second, because a picture that jumps faster would flicker.
        place.y -= 24 * pow(sin(time * .pi), 2) * hops * sky.unit
        // The puff startles it, and then the rocket comes to life right in front of its snout.
        let startled = bump(fizzles + 0.1, at: time) + bump(ignites + 0.05, at: time) + 0.5 * bump(hiccups, at: time)
        place.y -= 22 * startled * sky.unit
        place.x -= 95 * sky.set.ease(ignites + 0.05, ignites + 0.4) * sky.unit
        // Something is wrong with it.
        let luck = sky.set.ease(isLuckyItself + 0.2, takesOff) * (time < takesOff ? 1 : 0)
        place.x += 3.5 * luck * sin(time * 42) * sky.unit
        // It turns around in the air when the puff startles it.
        let turned = sky.set.ease(fizzles + 0.1, fizzles + 0.6)
        let far = pow(StageSet.progress(takesOff + 0.95, isGone, at: time), 1.1)
        var stand = Stand(
            place: place, scale: (1.3 - 0.36 * down) * (1 - 0.95 * far), facing: start + (-1 - start) * turned)
        if time > takesOff {
            func fly(_ time: Double) -> CGPoint {
                let way = pow(StageSet.progress(takesOff, isGone, at: time), 1.3)
                return loop(from: place, to: farAway(sky), by: way, radius: 125, sky)
            }
            stand.place = fly(time)
            // Not at once, because the way has a corner after the loop.
            let (last, next) = (fly(time - 0.1), fly(time + 0.1))
            stand.tilt = atan2(next.y - last.y, next.x - last.x)
        }
        return stand
    }

    private static let pigFloor: CGFloat = 735
    private static func farAway(_ sky: Sky) -> CGPoint { sky.place(1130, 130) }

    /// Nil while the pig stands.
    private static func stride(at time: Double) -> Double? {
        // Its legs don't believe that it can fly.
        if time > takesOff { return time * 16 }
        return [trots, makesRoom, helps].contains { ($0.start..<$0.end).contains(time) } ? time * 6.2 : nil
    }

    private static func pigMouth(_ sky: Sky) -> CGPoint { pigStand(sky).spot(SparkPig.mouth, sky) }

    /// A single hop.
    private static func bump(_ start: Double, at time: Double) -> Double {
        sin(StageSet.progress(start, start + 0.35, at: time) * .pi)
    }

    private static func addPig(_ sky: Sky, to batch: inout SpriteBatch) {
        let time = sky.set.time
        let stand = pigStand(sky)
        var figure = SparkPig()
        figure.stride = stride(at: time)
        // It opens its mouth for each leaf, for the stem and for the burp.
        let opens = bites + [slurps + 0.1, eatsHeart + 0.15, burps, hiccups]
        figure.bite =
            opens.map { StageSet.ease($0 - 0.35, $0 - 0.1, at: time) - StageSet.ease($0 + 0.05, $0 + 0.17, at: time) }
            .max() ?? 0
        // Whee!
        if time > takesOff { figure.bite = 1 }
        // The cheeks are full after each bite, and before the burp.
        let isFull =
            (time > bites[0] ? 1 - StageSet.ease(slurps + 0.6, slurps + 0.7, at: time) : 0)
            + StageSet.ease(eatsHeart + 0.2, eatsHeart + 0.3, at: time)
            - StageSet.ease(makesRoom.start, makesRoom.start + 0.2, at: time)
        figure.cheek =
            isFull * (0.7 + 0.3 * sin(time * 22))
            + [burps, hiccups]
            .map { StageSet.ease($0 - 0.6, $0 - 0.35, at: time) - StageSet.ease($0 - 0.2, $0, at: time) }
            .reduce(0, +)
        if time > trots.start { figure.wag = sin(time * 9) }
        figure.eye = eye(at: time)
        // It saw that, and then this.
        figure.shock =
            StageSet.ease(isLuckyItself + 0.2, isLuckyItself + 0.4, at: time)
            - StageSet.ease(takesOff - 0.05, takesOff + 0.05, at: time)
            + StageSet.ease(fizzles + 0.1, fizzles + 0.3, at: time)
            - StageSet.ease(helps.end - 0.1, helps.end, at: time)
            + StageSet.ease(ignites, ignites + 0.1, at: time) - StageSet.ease(lastDigit, lastDigit + 0.2, at: time)
        let glow = sky.set.ease(pig + 0.4, pig + 0.8)
        let luck = StageSet.ease(isLuckyItself, isLuckyItself + 0.4, at: time)
        let shine = SparkPig.skin.components * Float(1 - luck) + leafColor.components * Float(luck)
        for x in [-50.0, 10, 65] {
            batch.sprites.append(
                .glow(
                    at: stand.spot(CGPoint(x: x, y: 0), sky), radius: (105 + 40 * luck) * stand.scale * sky.unit,
                    color: shine,
                    strength: (0.2 + 0.45 * luck) * glow))
        }
        var strokes = figure.strokes
        for index in strokes.indices {
            strokes[index].points = strokes[index].points.map(stand.turned)
            if let tile = strokes[index].tile {
                strokes[index].tile = tile * stand.scale
                // So much luck makes it green in the face.
                strokes[index].color += (leafFilling.color - strokes[index].color) * Float(0.6 * luck)
            }
        }
        if time > takesOff - 0.45 { addTrail(stand, sky, to: &batch) }
        add(strokes, from: pig, to: .infinity, at: stand.place, grain: 0.35 + stand.scale / 2, sky, to: &batch)
        addFace(figure, stand, light: glow, sky, to: &batch)
    }

    /// The fire of a pig that flies like a rocket.
    private static func addTrail(_ stand: Stand, _ sky: Sky, to batch: inout SpriteBatch) {
        // First only a spark.
        let fire = sky.set.ease(takesOff - 0.45, takesOff + 0.1)
        // In one piece, because a trail of single sparks would flicker wherever it passes.
        let wave = 16 * sin(sky.set.time * 9) * fire
        for (length, thickness, color) in [(12 + 230 * fire, 7.0, leafColor), (12 + 60 * fire, 5, Paint.gold)] {
            func spot(_ way: Double, _ y: Double) -> CGPoint {
                stand.spot(CGPoint(x: 95 + length * way, y: y), sky)
            }
            batch.sprites.append(
                .streak(
                    from: spot(1, -wave), through: spot(0.5, wave), to: spot(0, 0), thickness: thickness * sky.unit,
                    color: color.components, opacity: 0.6))
        }
    }

    /// Its open mouth, and the white of its eye with a pupil that follows whatever goes on. The other eyes are only
    /// lines.
    private static func addFace(
        _ figure: SparkPig, _ stand: Stand, light: Double, _ sky: Sky, to batch: inout SpriteBatch
    ) {
        let time = sky.set.time
        let scale = stand.scale * sky.unit
        var (white, dark) = (SIMD4<Float>(1, 1, 1, 1), Paint.ink.components)
        white.w = Float(light)
        dark.w = Float(light)
        for (top, bottom) in figure.throat {
            batch.sprites.append(
                .line(
                    from: stand.spot(top, sky), to: stand.spot(bottom, sky), width: 6 * scale,
                    color: Paint.wine.components))
        }
        if let tongue = figure.tongue {
            batch.sprites.append(
                .line(
                    from: stand.spot(tongue.left, sky), to: stand.spot(tongue.right, sky), width: 15 * scale,
                    color: SparkPig.skin.components))
        }
        guard let ball = figure.eyeball else { return }
        let middle = stand.spot(SparkPig.eye, sky)
        var target = time < heart - 1 ? cloverPlace(sky) : dudPlace(at: time, sky)
        // At last it watches the clover, then its own back, and then it can't believe the view.
        if time > hiccups { target = lastClover(sky) }
        if time > isLuckyItself + 0.25 { target = stand.spot(CGPoint(x: 200, y: -40), sky) }
        if time > takesOff { target = stand.spot(CGPoint(x: -300, y: 120), sky) }
        let way = CGPoint(x: target.x - middle.x, y: target.y - middle.y)
        let step = ball.reach * scale / max(hypot(way.x, way.y), 1)
        batch.sprites += [
            .disc(at: middle, radius: ball.white * scale, color: white),
            .disc(
                at: CGPoint(x: middle.x + way.x * step, y: middle.y + way.y * step),
                radius: ball.pupil * scale, color: dark),
        ]
    }

    private static func eye(at time: Double) -> SparkPig.Eye {
        switch time {
        case (hiccups + 0.1)...: .wide
        case (heart + 0.4)..<eatsHeart, (lastDigit + 0.5)..<yearSinks: .inLove
        case bites[0]..<makesRoom.start, (burps - 0.5)..<ignites, (hiccups - 0.5)..<hiccups + 0.1: .happy
        case (fizzles + 0.1)..<helps.end, ignites..<lastDigit + 0.5: .wide
        default: .open
        }
    }

    /// The pig gives back some of the clover's luck. It lands on the rocket and sinks into it. The rest comes up when
    /// the show is over.
    private static func addLuck(_ sky: Sky, to batch: inout SpriteBatch) {
        let time = sky.set.time
        if time > burps, time < ignites {
            let way = StageSet.progress(burps, isLucky, at: time)
            let sinks = StageSet.ease(isLucky, isLucky + 0.45, at: time)
            var place = pigMouth(sky).mixed(with: dudPlace(at: isLucky, sky), by: way)
            place.y -= 95 * sin(way * .pi) * sky.unit
            addLeaves(at: place, scale: (0.15 + 0.45 * way) * (1 - sinks), turn: way * 5 + sinks * 2, sky, to: &batch)
        }
        if time > hiccups, time < takesOff {
            let way = StageSet.progress(hiccups, isLuckyItself, at: time)
            let sinks = StageSet.ease(isLuckyItself + 0.1, isLuckyItself + 0.5, at: time)
            addLeaves(at: lastClover(sky), scale: (0.15 + 0.45 * way) * (1 - sinks), turn: -way * 3, sky, to: &batch)
        }
    }

    /// Up out of its mouth, and down on its back.
    private static func lastClover(_ sky: Sky) -> CGPoint {
        let way = sky.set.progress(hiccups, isLuckyItself)
        var place = pigMouth(sky).mixed(with: pigStand(sky).spot(CGPoint(x: 20, y: -60), sky), by: way)
        place.y -= 330 * sin(way * .pi) * sky.unit
        return place
    }

    /// Far away a star twinkles, and then the pig burps for the last time.
    private static func addFarewell(_ sky: Sky, to batch: inout SpriteBatch) {
        let time = sky.set.time
        let star = farAway(sky)
        let twinkle = sin(StageSet.progress(isGone, isGone + twinkles, at: time) * .pi)
        if twinkle > 0.01 {
            batch.sprites += [
                .glow(at: star, radius: 70 * sky.unit, color: Paint.gold.components, strength: 0.6 * twinkle),
                .sparkle(
                    at: star, outer: 44 * twinkle * sky.unit, inner: 7 * twinkle * sky.unit,
                    color: Paint.gold.components),
            ]
        }
        SparkPicture(
            strokes: heart(size: 0.45), bursts: lastHeart, sinks: lastHeartSinks, grain: 0.8
        )
        .add(at: star, unit: sky.unit, time: time, to: &batch)
    }

    /// A small clover that the pig brings up. It doesn't burst, so it starts as a picture that has already formed.
    private static func addLeaves(
        at place: CGPoint, scale: CGFloat, turn: Double, _ sky: Sky, to batch: inout SpriteBatch
    ) {
        guard scale > 0.02 else { return }
        let leaves = (0..<4).flatMap { index in
            [leafFilling, leafLine].map { $0.turned(by: Double(index) * .pi / 2 + turn).scaled(by: scale) }
        }
        SparkPicture(strokes: leaves, bursts: burps - 1, sinks: .infinity, grain: 0.4 + 0.65 * scale)
            .add(at: place, unit: sky.unit, time: sky.set.time, to: &batch)
    }

    private static let heartFilling = SparkPicture.Stroke(
        filling: .heart(at: .zero, size: 1.2), step: 10, Color(hex: 0xFF8398))

    private static let heartLine = SparkPicture.Stroke(
        .heart(at: .zero, size: 1.25), sparks: 74, .heartRed)

    private static func heart(size: Double) -> [SparkPicture.Stroke] {
        [heartFilling, heartLine].map { $0.scaled(by: size) }
    }

    private static func addHeart(_ sky: Sky, to batch: inout SpriteBatch) {
        let strokes = heart(size: 1 + 0.04 * sin((sky.set.time - heart) * 2 * .pi)).map { stroke in
            var part = stroke
            part.meal = (eatsHeart, 0.4 / Double(part.points.count), pigMouth(sky))
            return part
        }
        add(strokes, from: heart, to: .infinity, at: sky.storyPlace(405, 330), sky, to: &batch)
    }

    // MARK: The year

    private static let digitColors = [0xFF3B57, 0x2F8BFF, 0x22C55E, 0xFF8F1F].map { Color(hex: $0) }

    private static let digitTints = [0xFFA0AC, 0x9AC6FF, 0x92E5AE, 0xFFD08A].map { Color(hex: $0) }
    /// The fat digits, around zero.
    private static let digits = DigitLine.all.map {
        $0.offsetBy(dx: -DigitLine.size.width / 2, dy: -DigitLine.size.height / 2).outlined(width: 30)
    }

    private static let digitFillings = digits.map { SparkPicture.Stroke(filling: $0, step: 5.6, .white) }

    private static let digitLines = digits.map { SparkPicture.Stroke($0, sparks: 96, .white) }

    /// A fat digit that is filled with light.
    private static func strokes(of digit: Int, at index: Int, angle: Double) -> [SparkPicture.Stroke] {
        let color = index % digitColors.count
        var (filling, line) = (digitFillings[digit], digitLines[digit])
        filling.color = digitTints[color].components
        line.color = digitColors[color].components
        return [filling, line].map { $0.scaled(by: 1.8).turned(by: angle) }
    }

    /// Never mirrored, because it has to be read.
    private static func addYear(_ sky: Sky, to batch: inout SpriteBatch) {
        let digits = DigitLine.digits(of: sky.set.newYear)
        let latecomer = digits.count - 1
        let time = sky.set.time
        // They lean over to see where the last one is, and its burst pushes them back.
        let nudge = max(0, time - lastDigit)
        let lean =
            0.2 * (sky.set.ease(fizzles + 0.5, fizzles + 1.1) - sky.set.ease(lastDigit, lastDigit + 0.15))
            - 0.12 * exp(-nudge * 4) * sin(min(nudge * 7, .pi))
        for (index, digit) in digits.enumerated() where index != latecomer {
            var center = digitPlace(index, sky)
            center.y -= hop(index, sky)
            add(strokes(of: digit, at: index, angle: lean), from: year, to: yearSinks, at: center, sky, to: &batch)
        }
        addPfft(sky, to: &batch)
        addDud(sky, to: &batch)
        // It is in such a hurry that it hangs askew at first, and it brings a shower of sparks.
        let since = max(0, time - lastDigit - 0.85)
        let askew = 0.35 * exp(-since * 3.2) * cos(since * 5)
        var goal = dudGoal(sky)
        goal.y -= hop(latecomer, sky)
        SparkPicture(
            strokes: strokes(of: digits[latecomer], at: latecomer, angle: askew), bursts: lastDigit, sinks: yearSinks
        )
        .add(at: goal, unit: sky.unit, time: time, to: &batch)
        addRing(
            digitColors[latecomer % digitColors.count].components, at: goal, bursts: lastDigit, reach: 310, sky,
            to: &batch)
    }

    private static func digitPlace(_ index: Int, _ sky: Sky) -> CGPoint {
        let last = CGFloat(DigitLine.digits(of: sky.set.newYear).count - 1)
        return sky.place(800 + (CGFloat(index) - last / 2) * 270, 360)
    }

    /// The place of the last digit, where the dud has to go.
    private static func dudGoal(_ sky: Sky) -> CGPoint {
        digitPlace(DigitLine.digits(of: sky.set.newYear).count - 1, sky)
    }

    /// The complete year hops, one digit after the other.
    private static func hop(_ index: Int, _ sky: Sky) -> CGFloat {
        let start = cheers + 0.15 * Double(index)
        return 46 * sky.unit * sin(sky.set.progress(start, start + 0.5) * .pi)
    }

    /// The letters p, f and t, on a line at the height 30.
    private static let letters = (
        p: [Path.line([(0, 0), (0, 52)]), .curve([(0, 6), (14, 0), (27, 8), (27, 22), (14, 31), (0, 25)])],
        f: [Path.curve([(24, -26), (12, -28), (8, -14), (8, 30)]), .line([(-2, 0), (20, 0)])],
        t: [Path.curve([(8, -18), (8, 20), (14, 30), (24, 27)]), .line([(-2, 0), (20, 0)])]
    )

    /// All that comes out of the dud: a puff of smoke with a word in it.
    private static func addPfft(_ sky: Sky, to batch: inout SpriteBatch) {
        let (time, unit) = (sky.set.time, sky.unit)
        let age = time - fizzles
        guard age > 0, age < 3.4 else { return }
        let center = dudGoal(sky)
        let size = (1 - exp(-age * 6)) * (1 + 0.06 * age)
        var smoke = Color(hex: 0xCFC9DE).components
        smoke.w = Float(0.85 * (1 - StageSet.ease(1.7, 3.1, at: age)))
        let puffs: [(CGFloat, CGFloat, CGFloat)] = [
            (-95, 6, 42), (-55, -22, 50), (-5, -34, 56), (48, -24, 52), (92, 4, 42), (50, 24, 44), (0, 28, 50),
            (-50, 26, 44),
        ]
        for (x, y, radius) in puffs {
            batch.sprites.append(
                .disc(
                    at: CGPoint(
                        x: center.x + x * size * unit, y: center.y + (y * size - 75 - 12 * age) * unit),
                    radius: radius * size * unit, color: smoke))
        }
        let word = [(letters.p, -62.0), (letters.f, -20), (letters.f, 14), (letters.t, 48)]
        let strokes = word.flatMap { lines, x in
            lines.map { line in
                SparkPicture.Stroke(
                    line.offsetBy(dx: x, dy: -10), sparks: Int(line.boundingRect.width + line.boundingRect.height) / 3,
                    Color(hex: 0x4B4262)
                ).scaled(by: 1.5)
            }
        }
        SparkPicture(strokes: strokes, bursts: fizzles, sinks: fizzles + 1.3)
            .add(at: CGPoint(x: center.x, y: center.y - 75 * unit), unit: unit, time: time, to: &batch)
    }

    /// Where the rocket with the last digit is.
    private static func dudPlace(at time: Double, _ sky: Sky) -> CGPoint {
        let unit = sky.unit
        let goal = dudGoal(sky)
        let floor = sky.place(0, 800).y
        let top = goal.y + 20 * unit
        switch time {
        case ..<fizzles:
            // It gets slower than the others, and staggers until it stands still in the air.
            let left = 1 - StageSet.progress(year - Fireworks.rise, fizzles, at: time)
            let staggers = sin(left * 16) * (1 - left) * StageSet.ease(0, 0.5, at: left)
            return CGPoint(
                x: goal.x + staggers * 16 * unit,
                y: top + (sky.set.size.height + 20 - top) * pow(left, 1.9))
        case ..<ignites:
            let way = StageSet.progress(fizzles + 0.15, lies, at: time)
            // It bounces once.
            let bounce = 34 * unit * sin(StageSet.progress(lies, lies + 0.35, at: time) * .pi)
            return CGPoint(x: goal.x + sin(way * 9) * 14 * unit, y: top + (floor - top) * way * way - bounce)
        default:
            return loop(
                from: CGPoint(x: goal.x + sin(9.0) * 14 * unit, y: floor), to: goal,
                by: pow(StageSet.progress(ignites, lastDigit, at: time), 1.35), sky)
        }
    }

    /// A loop, and then straight up. This is how everything flies that has been touched by the clover.
    private static func loop(
        from start: CGPoint, to goal: CGPoint, by way: Double, radius: CGFloat = 95, _ sky: Sky
    ) -> CGPoint {
        let part = 0.62
        if way < part {
            let turn = way / part * 2 * .pi
            return CGPoint(
                x: start.x + sin(turn) * radius * sky.unit, y: start.y - (1 - cos(turn)) * radius * sky.unit)
        }
        let up = (way - part) / (1 - part)
        return CGPoint(
            x: start.x + (goal.x - start.x) * up + sin(up * .pi) * 30 * sky.unit, y: start.y + (goal.y - start.y) * up)
    }

    private static func addDud(_ sky: Sky, to batch: inout SpriteBatch) {
        let time = sky.set.time
        let burnsOut = lastDigit + 0.3
        guard time > year - Fireworks.rise, time < burnsOut else { return }
        func place(_ time: Double) -> CGPoint { dudPlace(at: time, sky) }
        let isBack = time > ignites
        let since = isBack ? ignites : 0
        // Bright on the way up, out on the way down.
        let fire =
            isBack
            ? StageSet.ease(ignites, ignites + 0.4, at: time) - StageSet.ease(lastDigit - 0.3, lastDigit, at: time)
            : 1 - StageSet.ease(fizzles - 0.7, fizzles, at: time)
        if (isLucky..<lastDigit).contains(time) {
            let luck =
                StageSet.ease(isLucky, isLucky + 0.5, at: time) - 0.55 * StageSet.ease(ignites, ignites + 0.5, at: time)
                - 0.45 * StageSet.ease(lastDigit - 0.3, lastDigit, at: time)
            batch.sprites.append(
                .glow(at: place(time), radius: 105 * sky.unit, color: leafColor.components, strength: 0.75 * luck))
        }
        if fire > 0.01 {
            for piece in 0..<(isBack ? 6 : 2) {
                let end = max(time - Double(piece) * 0.12, since)
                let start = max(end - 0.12, since)
                batch.sprites.append(
                    .streak(
                        from: place(start), through: place((start + end) / 2), to: place(end),
                        thickness: 3.4 * sky.unit,
                        color: (isBack && piece > 0 ? leafColor : Paint.gold).components,
                        opacity: fire * (0.95 - 0.15 * Double(piece))))
            }
        }
        guard time < lastDigit else { return }
        // It gets smaller on its way up.
        let (now, size) = (place(time), sky.unit * (1.9 - 1.1 * sky.set.ease(ignites + 0.5, lastDigit)))
        if (fizzles..<ignites).contains(time) {
            // It turns over and falls on its nose, and then it lies on its side until the luck wakes it up.
            let wakes = StageSet.ease(isLucky + 0.25, ignites, at: time)
            let turn =
                StageSet.ease(fizzles, fizzles + 0.5, at: time) * .pi - StageSet.ease(lies, lies + 0.35, at: time) * .pi
                / 2
                + 0.5 * wakes * sin(time * 24)
            addRocket(at: now, before: CGPoint(x: now.x - sin(turn), y: now.y + cos(turn)), unit: size, to: &batch)
        } else {
            let before = max(time - 0.05, since)
            let (from, to) = (place(before), place(before + 0.05))
            addRocket(
                at: now, before: CGPoint(x: now.x - to.x + from.x, y: now.y - to.y + from.y), unit: size, to: &batch)
        }
    }

    /// The rocket itself, on its stick. `before` is where it was a moment ago, so it knows where to point.
    private static func addRocket(
        at place: CGPoint, before: CGPoint, unit: CGFloat, to batch: inout SpriteBatch
    ) {
        let (dx, dy) = (place.x - before.x, place.y - before.y)
        let length = max(hypot(dx, dy), 0.001)
        func point(_ distance: CGFloat) -> CGPoint {
            CGPoint(x: place.x + dx / length * distance * unit, y: place.y + dy / length * distance * unit)
        }
        batch.sprites += [
            .line(from: point(-34), to: point(0), width: 3 * unit, color: Paint.cookie.components),
            .line(from: point(-6), to: point(18), width: 12 * unit, color: Paint.ink.components),
            .line(from: point(-6), to: point(18), width: 9 * unit, color: Paint.cranberry.components),
            .line(from: point(17), to: point(22), width: 6 * unit, color: Paint.gold.components),
        ]
    }
}
