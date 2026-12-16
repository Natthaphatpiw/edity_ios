import Testing
@testable import Edity
import Foundation

struct DecodingTests {
    @Test func unknownValuesAndMissingFieldsSurvive() throws {
        let j = try JSONDecoder().decode(JobPost.self, from: Data(#"{"id":"job_1","title":"ก","category":"new-thing","platforms":["tiktok",5,"zzz"],"budgetMin":"x","extra":1}"#.utf8))
        #expect(j.id == "job_1")
        #expect(j.category.rawValue == "new-thing")
        #expect(j.platforms.map(\.rawValue) == ["tiktok", "zzz"])
        #expect(j.budgetMin == 0)
    }

    @Test func numbersAndDatesReadLikeTheWebsite() {
        #expect(Fmt.baht(3500, 6000) == "฿3,500–6,000")
        #expect(Fmt.count(182_000) == "182K")
        #expect(Fmt.count(1_200_000) == "1.2M")
        #expect(Fmt.bytes(1_288_490_189) == "1.2 GB")
        #expect(Fmt.date("2026-12-15T15:25:44.101Z") != nil)
        #expect(Fmt.day(Fmt.date("2026-12-09")!) == "2026-12-09")
    }

    @Test func websiteAddressesFindTheirScreen() {
        #expect(Route.of(URL(string: "https://www.edityaicreate.com/orders/ord_1")!)?.route == .order("ord_1"))
        #expect(Route.of(URL(string: "https://www.edityaicreate.com/hire/creators/cr_1")!)?.route == .creator("cr_1"))
        #expect(Route.of(URL(string: "https://www.edityaicreate.com/admin")!) == nil)
    }
}
