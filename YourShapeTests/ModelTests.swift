import XCTest
import CoreGraphics
@testable import YourShape

final class ModelTests: XCTestCase {
    func testShapeCatalogCoversBasicLettersAndDigits() throws {
        XCTAssertEqual(ShapeType.basicShapes.count, 5)
        XCTAssertEqual(ShapeType.letters.count, 26)
        XCTAssertEqual(ShapeType.digits.count, 10)
        XCTAssertEqual(ShapeType.supportedShapes.count, 41)
        XCTAssertEqual(ShapeType.showcaseTemplates.count, 6)
        XCTAssertEqual(ShapeType.letter("a").id, "letter_A")
    }

    func testProjectCodableRoundTrip() throws {
        let project = Project(
            name: "测试作品",
            shape: .letter("B"),
            photos: [PhotoItem(order: 0, pixelSize: CGSize(width: 1200, height: 900))],
            configuration: EditorConfiguration(
                density: 0.75,
                imageSpacing: 6,
                overallScale: 1.1,
                overallOffset: CGSize(width: 4, height: -3),
                backgroundColorHex: "#FFFFFF",
                photoAssignmentMode: .shuffled
            )
        )
        let data = try JSONEncoder().encode(project)
        let decoded = try JSONDecoder().decode(Project.self, from: data)

        XCTAssertEqual(decoded.id, project.id)
        XCTAssertEqual(decoded.name, "测试作品")
        XCTAssertEqual(decoded.shape.id, "letter_B")
        XCTAssertEqual(decoded.photos.count, 1)
        XCTAssertEqual(decoded.photos[0].pixelSize, CGSize(width: 1200, height: 900))
        XCTAssertEqual(decoded.configuration.density, 0.75)
        XCTAssertEqual(decoded.configuration.imageSpacing, 6)
        XCTAssertEqual(decoded.configuration.overallOffset, CGSize(width: 4, height: -3))
        XCTAssertEqual(decoded.configuration.photoAssignmentMode, .shuffled)
    }

    func testRoutesAreHashableWithAssociatedValues() {
        let id = UUID()
        let routes: [AppRoute] = [
            .create(shapeTemplate: .heart),
            .editor(projectID: id),
            .preview(projectID: id),
            .settings
        ]
        XCTAssertEqual(Set(routes).count, 4)
        XCTAssertEqual(AppRoute.editor(projectID: id), AppRoute.editor(projectID: id))
    }
}
