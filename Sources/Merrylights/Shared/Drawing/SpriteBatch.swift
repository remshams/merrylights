/// Small pictures that share a sheet, back to front. The graphics chip draws the whole list in one call, and a frame
/// is one or a few batches.
struct SpriteBatch {
    var sprites: [Sprite] = []
    /// The images that the sprites of the kind `.image` show.
    var sheet: SpriteSheet?
}
