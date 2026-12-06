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
    /// Curled up asleep, the same cat as on meowtown.app (Alvin: one look everywhere). Eyes shut, blush ("k"),
    /// paws tucked under the chin, tail round the front.
    public static let sleep: [String] = [
        "................o.......o.",
        ".....ooooooooo.obo.....obo",
        "...oobsbbsbbsbbobpooooopbo",
        "..obbsbbsbbsbbbobbbsbsbbbo",
        ".obbbsbbsbbsbbbobbbbbbbbbo",
        ".obbbbbbbbbbbbboboobbboobo",
        "obbbbbbbbbbbbbbokbbbpbbbko",
        "obbbbbbbbbbbbbbobccococcbo",
        "obooooooooooobbbobcccccbo.",
        "oobsbbsbbsbccooocccooccco.",
        ".oooooooooooooooooooooooo.",
    ]
    /// Lying down awake: the same shape with eyes open.
    public static let loaf: [String] = [
        "................o.......o.",
        ".....ooooooooo.obo.....obo",
        "...oobsbbsbbsbbobpooooopbo",
        "..obbsbbsbbsbbbobbbsbsbbbo",
        ".obbbsbbsbbsbbbobbbbbbbbbo",
        ".obbbbbbbbbbbbbobbebbbebbo",
        "obbbbbbbbbbbbbbokbbbpbbbko",
        "obbbbbbbbbbbbbbobccococcbo",
        "obooooooooooobbbobcccccbo.",
        "oobsbbsbbsbccooocccooccco.",
        ".oooooooooooooooooooooooo.",
    ]
}
