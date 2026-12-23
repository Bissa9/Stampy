import XCTest
@testable import Stampy

@MainActor
final class StampViewModelTests: XCTestCase {
    func testFetchPublishesStampsAndClearsTheError() async {
        let service = FakeStampService()
        service.stamps = [SampleStamp.make(name: "Penny Black")]
        let viewModel = StampViewModel(stampService: service)

        await viewModel.fetchStamps()

        XCTAssertEqual(viewModel.stamps.map(\.name), ["Penny Black"])
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNil(viewModel.loadError)
    }

    func testFetchFailureKeepsStampsAlreadyOnScreen() async {
        let service = FakeStampService()
        service.stamps = [SampleStamp.make(name: "Kept")]
        let viewModel = StampViewModel(stampService: service)
        await viewModel.fetchStamps()

        service.fetchError = StubError(message: "The catalog is offline.")
        await viewModel.fetchStamps()

        XCTAssertEqual(viewModel.stamps.map(\.name), ["Kept"])
        XCTAssertEqual(viewModel.loadError, "The catalog is offline.")
        XCTAssertFalse(viewModel.isLoading)
    }

    func testFetchFailureOnAnEmptyCatalogSurfacesTheError() async {
        let service = FakeStampService()
        service.fetchError = StubError(message: "Missing permission.")
        let viewModel = StampViewModel(stampService: service)

        await viewModel.fetchStamps()

        XCTAssertTrue(viewModel.stamps.isEmpty)
        XCTAssertEqual(viewModel.loadError, "Missing permission.")
        XCTAssertFalse(viewModel.isLoading)
    }

    func testUploadRequiresAnImageAndARealName() {
        let viewModel = AddStampViewModel(stampService: FakeStampService())

        XCTAssertFalse(viewModel.canUpload)
        XCTAssertEqual(viewModel.menuCategory, "Rubbers")

        viewModel.name = "   "
        viewModel.image = SampleImage.pixel()
        XCTAssertFalse(viewModel.canUpload)

        viewModel.name = "Penny Black"
        XCTAssertTrue(viewModel.canUpload)
    }

    func testSetImageDataClearsTheImageWhenTheBytesAreNotAPicture() {
        let viewModel = AddStampViewModel(stampService: FakeStampService())
        viewModel.setImageData(SampleImage.pixel().pngData())
        XCTAssertNotNil(viewModel.image)

        viewModel.setImageData(Data([0x00, 0x01, 0x02]))
        XCTAssertNil(viewModel.image)

        viewModel.setImageData(nil)
        XCTAssertNil(viewModel.image)
    }

    func testUploadWithoutAnImageDoesNotCallTheService() async {
        let service = FakeStampService()
        let viewModel = AddStampViewModel(stampService: service)
        viewModel.name = "Penny Black"

        let uploaded = await viewModel.upload()

        XCTAssertFalse(uploaded)
        XCTAssertFalse(viewModel.isUploading)
        XCTAssertTrue(service.uploadedNames.isEmpty)
    }

    func testUploadFailureShowsTheServiceMessage() async {
        let service = FakeStampService()
        service.uploadError = StubError(message: "Sign in before uploading a stamp.")
        let viewModel = AddStampViewModel(stampService: service)
        viewModel.name = "Penny Black"
        viewModel.image = SampleImage.pixel()

        let uploaded = await viewModel.upload()

        XCTAssertFalse(uploaded)
        XCTAssertEqual(viewModel.errorMessage, "Sign in before uploading a stamp.")
        XCTAssertFalse(viewModel.isUploading)
    }

    func testUploadSuccessReturnsTrue() async {
        let service = FakeStampService()
        let viewModel = AddStampViewModel(stampService: service)
        viewModel.name = "Penny Black"
        viewModel.image = SampleImage.pixel()

        let uploaded = await viewModel.upload()

        XCTAssertTrue(uploaded)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(service.uploadedNames, ["Penny Black"])
    }

    func testCanUploadIsFalseWhileTheUploadIsInFlight() async {
        let started = XCTestExpectation(description: "upload started")
        let service = GateStampService(started: started)
        let viewModel = AddStampViewModel(stampService: service)
        viewModel.name = "Penny Black"
        viewModel.image = SampleImage.pixel()

        let task = Task { await viewModel.upload() }
        await fulfillment(of: [started], timeout: 2)

        XCTAssertTrue(viewModel.isUploading)
        XCTAssertFalse(viewModel.canUpload)

        service.release()
        let uploaded = await task.value
        XCTAssertTrue(uploaded)
        XCTAssertFalse(viewModel.isUploading)
        XCTAssertTrue(viewModel.canUpload)
    }
}
