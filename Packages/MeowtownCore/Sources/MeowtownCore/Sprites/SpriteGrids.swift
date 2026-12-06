// Generated from the design board. One character per pixel.
// o outline, b body, s stripe, c chest, p pink (nose), k blush, e eye, . transparent

public enum SpriteGrids {
    public static let head: [String] = [
        ".o....o.",
        "obo..obo",
        "obboobbo",
        "obbbbbbo",
        "obebbebo",
        "obbcpcbo",
        "obbccbbo",
        ".oooooo.",
    ]
    public static let colinHead: [String] = [
        ".o....o.",
        "obo..obo",
        "obboobbo",
        "obbssbbo",
        "obebbebo",
        "obbcpcbo",
        "obbccbbo",
        ".oooooo.",
    ]
    public static let sit: [String] = [
        ".........o....o..",
        "........obo..obo.",
        "........obboobbo.",
        "........obbbbbbo.",
        "........obebbebo.",
        "........obbcpcbo.",
        "........obbccbbo.",
        ".......obbbbbbo..",
        "......obbsbbcco..",
        "......obsbbbcco..",
        ".o...obbsbbbcco..",
        "oso..obsbbbbcco..",
        "obo..obbbbbbcco..",
        "oso..obbbbbbcbo..",
        ".obsbocccbbbcbco.",
        "...oo.oooooooooo.",
    ]
    public static let colinSit: [String] = [
        ".........o....o..",
        "........obo..obo.",
        "........obboobbo.",
        "........obbssbbo.",
        "........obebbebo.",
        "........obbcpcbo.",
        "........obbccbbo.",
        ".......obbbbbbo..",
        "......obbsbbcco..",
        "......obsbbbcco..",
        ".o...obbsbbbcco..",
        "oso..obsbbbbcco..",
        "obo..obbbbbbcco..",
        "oso..obbbbbbcbo..",
        ".obsbocccbbbcbco.",
        "...oo.oooooooooo.",
    ]
    public static let walk: [String] = [
        ".............o....o.",
        "............obo..obo",
        "oo..........obboobbo",
        "oso.........obbbbbbo",
        ".ob.ooooooooobebbebo",
        "..obbsbbsbbbobbcpcbo",
        "...obsbbsbbbobbccbbo",
        "...obbbbbbbbobbbbbo.",
        "...occcccccccbbbbo..",
        "...ooooooooooooooo..",
        "....o.o.....o.o.....",
        "...o...o.....oo.....",
        "..c.....c....cc.....",
    ]
    /// Lying down asleep: the same head as the sitting cat (Alvin: one size and one face in every pose),
    /// eyes shut with a little blush, body stretched out behind. The website uses this cat too.
    public static let sleep: [String] = [
        "..............o....o..",
        ".............obo..obo.",
        ".............obboobbo.",
        "....oooooooooobbbbbbo.",
        "..oobbsbbsbbsobzbbzbo.",
        ".obbbsbbsbbsbokbcpcko.",
        "obbbbbbbbbbbbbobbccbbo",
        "obbbbbbbbbbbbbbobbbbo.",
        "obbbbbbbbbbbbboccocco.",
        ".ooooooooooooooooooo..",
    ]
    /// Lying down awake: the same shape with eyes open.
    public static let loaf: [String] = [
        "..............o....o..",
        ".............obo..obo.",
        ".............obboobbo.",
        "....oooooooooobbbbbbo.",
        "..oobbsbbsbbsobebbebo.",
        ".obbbsbbsbbsbobbcpcbo.",
        "obbbbbbbbbbbbbobbccbbo",
        "obbbbbbbbbbbbbbobbbbo.",
        "obbbbbbbbbbbbboccocco.",
        ".ooooooooooooooooooo..",
    ]
}
