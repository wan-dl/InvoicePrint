import Foundation

enum InvoiceSelection {
    static func targetCents(_ input: String) -> Int? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.range(of: #"^[0-9]+(?:\.[0-9]{1,2})?$"#, options: .regularExpression) != nil else { return nil }
        let parts = text.components(separatedBy: ".")
        let fraction = parts.count == 2 ? parts[1] : ""
        guard let cents = Int(parts[0] + fraction.padding(toLength: 2, withPad: "0", startingAt: 0)),
              cents > 0 else { return nil }
        return cents
    }

    static func match(_ candidates: [(id: UUID, cents: Int)], target: Int) throws -> (Set<UUID>, Int) {
        let eligible = candidates.filter { $0.cents > 0 }
        var remaining = target
        for candidate in eligible {
            if candidate.cents > remaining { remaining = -1; break }
            remaining -= candidate.cents
        }
        if remaining > 0 { return ([], 0) }
        if remaining == 0 { return (Set(eligible.map(\.id)), target) }

        // Each reachable sum records the last invoice added to it.
        var sums = [0]
        var lastInvoice: [Int: Int] = [:]
        var best: Int?
        search: for (index, candidate) in eligible.enumerated() {
            let priorCount = sums.count
            for position in 0..<priorCount {
                if position.isMultiple(of: 1024) { try Task.checkCancellation() }
                let prior = sums[position]
                guard prior <= Int.max - candidate.cents else { continue }
                let sum = prior + candidate.cents
                if sum >= target {
                    if best == nil || sum < best! {
                        best = sum
                        lastInvoice[sum] = index
                    }
                    if sum == target { break search }
                    continue
                }
                guard lastInvoice[sum] == nil else { continue }
                lastInvoice[sum] = index
                sums.append(sum)
            }
        }
        guard let best else { return ([], 0) }
        var ids = Set<UUID>()
        var sum = best
        while let index = lastInvoice[sum] {
            ids.insert(eligible[index].id)
            sum -= eligible[index].cents
        }
        return (ids, best)
    }
}
