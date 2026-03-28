import Foundation

struct Organization: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var description: String
    var websiteURL: String
    var logoName: String       // SF Symbol or asset name
    var category: OrgCategory
    var stripeAccountID: String // Stripe Connect account for payouts

    enum OrgCategory: String, CaseIterable, Codable {
        case political = "Political"
        case religious = "Religious"
        case environmental = "Environmental"
        case social = "Social"
        case other = "Other"
    }

    static let presets: [Organization] = [
        Organization(
            id: "westboro",
            name: "Westboro Baptist Church",
            description: "Known for controversial protest campaigns",
            websiteURL: "https://www.godhatesfags.com",
            logoName: "building.columns.fill",
            category: .religious,
            stripeAccountID: "acct_placeholder_westboro"
        ),
        Organization(
            id: "peta",
            name: "PETA",
            description: "People for the Ethical Treatment of Animals",
            websiteURL: "https://www.peta.org",
            logoName: "hare.fill",
            category: .social,
            stripeAccountID: "acct_placeholder_peta"
        ),
        Organization(
            id: "nra",
            name: "NRA",
            description: "National Rifle Association",
            websiteURL: "https://home.nra.org",
            logoName: "scope",
            category: .political,
            stripeAccountID: "acct_placeholder_nra"
        ),
        Organization(
            id: "greenpeace",
            name: "Greenpeace",
            description: "Environmental advocacy organization",
            websiteURL: "https://www.greenpeace.org",
            logoName: "leaf.fill",
            category: .environmental,
            stripeAccountID: "acct_placeholder_greenpeace"
        ),
        Organization(
            id: "planned_parenthood",
            name: "Planned Parenthood",
            description: "Reproductive healthcare provider",
            websiteURL: "https://www.plannedparenthood.org",
            logoName: "cross.fill",
            category: .social,
            stripeAccountID: "acct_placeholder_pp"
        ),
        Organization(
            id: "heritage_foundation",
            name: "Heritage Foundation",
            description: "Conservative public policy think tank",
            websiteURL: "https://www.heritage.org",
            logoName: "building.2.fill",
            category: .political,
            stripeAccountID: "acct_placeholder_heritage"
        ),
        Organization(
            id: "aclu",
            name: "ACLU",
            description: "American Civil Liberties Union",
            websiteURL: "https://www.aclu.org",
            logoName: "scale.3d",
            category: .social,
            stripeAccountID: "acct_placeholder_aclu"
        ),
        Organization(
            id: "custom",
            name: "Custom Organization",
            description: "Add your own organization",
            websiteURL: "",
            logoName: "plus.circle.fill",
            category: .other,
            stripeAccountID: ""
        )
    ]
}
