import Foundation
import PDFKit

let path = CommandLine.arguments[1]
let url = URL(fileURLWithPath: path)
if let doc = PDFDocument(url: url) {
    for i in 0..<doc.pageCount {
        if let page = doc.page(at: i) {
            let text = page.string ?? ""
            print("\n===== PAGE \(i + 1) / \(doc.pageCount) =====\n")
            print(text)
        }
    }
}
