import Foundation

/// Binary min-heap keyed by priority, used by Dijkstra in `TrailGraph`.
struct MinHeap {
    private var items: [(id: Int64, priority: Double)] = []

    var isEmpty: Bool { items.isEmpty }

    mutating func push(_ id: Int64, priority: Double) {
        items.append((id, priority))
        var child = items.count - 1
        while child > 0 {
            let parent = (child - 1) / 2
            guard items[child].priority < items[parent].priority else { break }
            items.swapAt(child, parent)
            child = parent
        }
    }

    mutating func pop() -> (id: Int64, priority: Double)? {
        guard !items.isEmpty else { return nil }
        items.swapAt(0, items.count - 1)
        let top = items.removeLast()
        var parent = 0
        while true {
            let left = parent * 2 + 1
            let right = left + 1
            var smallest = parent
            if left < items.count, items[left].priority < items[smallest].priority { smallest = left }
            if right < items.count, items[right].priority < items[smallest].priority { smallest = right }
            guard smallest != parent else { break }
            items.swapAt(parent, smallest)
            parent = smallest
        }
        return top
    }
}
