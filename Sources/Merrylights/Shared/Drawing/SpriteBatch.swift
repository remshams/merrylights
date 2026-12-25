/// Small pictures that share a sheet, back to front. The graphics chip draws the whole list in one call, and a frame
/// is one or a few batches.
struct SpriteBatch: Equatable {
    var sprites: [Sprite] = []
    /// The images that the sprites of the kind `.image` show.
    var sheet: SpriteSheet?

    static func == (one: SpriteBatch, other: SpriteBatch) -> Bool {
        // Most frames differ, so this looks first where they do. Snow comes first and falls. Without snow the cable
        // comes first and never moves, but one of the last charms nearly always swings.
        one.sheet === other.sheet && one.sprites.first == other.sprites.first
            && one.sprites.reversed().elementsEqual(other.sprites.reversed())
    }
}
