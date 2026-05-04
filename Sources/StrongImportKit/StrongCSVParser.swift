import Foundation

struct StrongCSVParser {
    func parse(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var isInsideQuotes = false
        var index = text.startIndex

        func finishField() {
            row.append(field)
            field = ""
        }

        func finishRow() {
            finishField()
            if row.count > 1 || row.first?.isEmpty == false {
                rows.append(row)
            }
            row = []
        }

        while index < text.endIndex {
            let character = text[index]

            if isInsideQuotes {
                if character == "\"" {
                    let nextIndex = text.index(after: index)
                    if nextIndex < text.endIndex, text[nextIndex] == "\"" {
                        field.append("\"")
                        index = text.index(after: nextIndex)
                    } else {
                        isInsideQuotes = false
                        index = nextIndex
                    }
                } else {
                    field.append(character)
                    index = text.index(after: index)
                }
                continue
            }

            switch character {
            case "\"":
                isInsideQuotes = true
                index = text.index(after: index)
            case ",":
                finishField()
                index = text.index(after: index)
            case "\n":
                finishRow()
                index = text.index(after: index)
            case "\r":
                finishRow()
                let nextIndex = text.index(after: index)
                if nextIndex < text.endIndex, text[nextIndex] == "\n" {
                    index = text.index(after: nextIndex)
                } else {
                    index = nextIndex
                }
            default:
                field.append(character)
                index = text.index(after: index)
            }
        }

        if !field.isEmpty || !row.isEmpty {
            finishRow()
        }

        return rows
    }
}
