import XCTest
@testable import LensCore

final class RecipeTests: XCTestCase {
    /// 与 docs/DESIGN.md §5 的示例保持一致
    func testDecodesDesignDocExample() throws {
        let json = """
        {
          "version": 1,
          "name": "我的人像",
          "lens": "L50",
          "film": "F4",
          "aperture": 2.0,
          "distanceMapping": "equivMag",
          "film_params": { "strength": 1.0, "grain": 0.6, "halation": 0.4 }
        }
        """
        let recipe = try JSONDecoder().decode(Recipe.self, from: Data(json.utf8))
        XCTAssertEqual(recipe.lens, "L50")
        XCTAssertEqual(recipe.film, "F4")
        XCTAssertEqual(recipe.aperture, 2.0)
        XCTAssertEqual(recipe.distanceMapping, .equivalentMagnification)
        XCTAssertEqual(recipe.filmParams.grain, 0.6)
        XCTAssertEqual(recipe.code, "L50 · F4 · f/2.0")
    }

    func testRoundTripUsesSnakeCaseFilmParams() throws {
        let recipe = Recipe(name: "测试", lens: LensParameters(lens: "L85", aperture: 1.4), film: FilmParameters(film: "F8"))
        let data = try JSONEncoder().encode(recipe)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertNotNil(object["film_params"])
        XCTAssertEqual(object["lens"] as? String, "L85")
        XCTAssertEqual(try JSONDecoder().decode(Recipe.self, from: data), recipe)
    }

    func testApplyingKeepsFocus() {
        let recipe = Recipe(name: "x", lens: LensParameters(lens: "L35", aperture: 4), film: FilmParameters(film: "F2", grain: 0.1))
        let lens = LensParameters(lens: "L50", aperture: 2, focusDistanceMeters: 3.2)
        let result = recipe.applied(to: lens, film: FilmParameters())
        XCTAssertEqual(result.lens.lens, "L35")
        XCTAssertEqual(result.lens.aperture, 4)
        XCTAssertEqual(result.lens.focusDistanceMeters, 3.2)
        XCTAssertEqual(result.film.film, "F2")
        XCTAssertEqual(result.film.grain, 0.1)
    }

    func testBypassCode() {
        let recipe = Recipe(name: "x", lens: LensParameters(lens: nil, aperture: 2.8), film: FilmParameters())
        XCTAssertEqual(recipe.code, "BYPASS · f/2.8")
    }
}
