import Foundation

public struct PlaybookSection: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let body: [String]
    /// Paragraphs shown after the vault-specific plan (only used when `showsPlan` is set).
    public let closing: [String]
    /// The vault-specific `heistPlan` is rendered inside this section.
    public let showsPlan: Bool
    /// The vault's own getaway strategy is rendered inside this section.
    public let showsRoute: Bool
}

/// Paraphrased fan summary of the general big-bank vault strategy.
public enum HeistPlaybook {
    public static let sourceName = "IGN GTA 6 Guide"
    public static let sourceURL = URL(string: "https://www.ign.com/wikis/gta-6/Big_Bank_Robbery_Strategies_and_How_to_Get_Into_Vaults")!
    public static let expectedWanted = "4★"

    public static let intro = "Big banks are the biggest single score. The vault is a mini-heist: it needs timing, it is loud, and it almost always ends in a police chase."

    public static let sections: [PlaybookSection] = [
        PlaybookSection(
            id: "get-in", title: "HOW TO GET INTO THE VAULT",
            body: [
                "You cannot break into a vault. You wait until bank security opens it, so your job is to get the route of the armored van that delivers the cash.",
                "Ask your fence for money tips until one of them gives you a van route, or stalk armored trucks yourself. Only vans with the Gruppe Sechs logo lead to a vault. Without the logo you can only rob the truck itself.",
            ],
            closing: [], showsPlan: false, showsRoute: false),
        PlaybookSection(
            id: "strategy", title: "ROBBERY STRATEGY",
            body: [
                "Vault jobs are loud and there is almost no stealth approach, so success comes from preparation. Stock up on ammo, Zombix and adrenaline, and body armor, and bring a getaway car that can survive a helicopter chase and collisions.",
                "You can stay quiet and take only the back rooms, but the payout is much smaller.",
            ],
            closing: ["Clear one major target at a time. Vault, safe and cash drawers together overfill your bags, and the response is extreme. If you get caught or wasted, you lose everything."],
            showsPlan: true, showsRoute: false),
        PlaybookSection(
            id: "escape", title: "ESCAPE",
            body: [
                "Once the robbery starts the police are alerted, and emptying a vault takes time. Expect a \(expectedWanted) wanted level with armored trucks and aggressive helicopters. Use a back exit if there is one, switch cars often and break line of sight.",
                "If your partner splits off with loot, they will fence it themselves once you are clear. When the heat is gone, sell the marked bills to your fence for the highest payout a single robbery can give.",
            ],
            closing: [], showsPlan: false, showsRoute: true),
    ]
}
