const std = @import("std");

pub const Action = enum { STAY, HIT, DOUBLE };

pub const Result = struct {
    action: Action,
    ev: f32,
};

pub const Deck = [10]u16;

pub const Game = struct {
    fn cardToIndex(card: u8) usize {
        if (card == 1 or card == 11) return 0;
        if (card >= 10) return 9;
        if (card == 0) return 1;
        return card - 1;
    }

    fn getCardValue(index: usize) u8 {
        if (index == 0) return 11;
        return @intCast(index + 1);
    }

    fn countCards(deck: Deck) f32 {
        var sum: f32 = 0;
        for (deck) |count| sum += @floatFromInt(count);
        return sum;
    }

    pub fn calculateHand(cards: []const u8) struct { val: u8, soft_aces: u8 } {
        var val: u8 = 0;
        var soft_aces: u8 = 0;

        for (cards) |c| {
            const idx = cardToIndex(c);
            val += getCardValue(idx);
            if (idx == 0) soft_aces += 1;
        }

        while (val > 21 and soft_aces > 0) {
            val -= 10;
            soft_aces -= 1;
        }
        return .{ .val = val, .soft_aces = soft_aces };
    }

    pub fn initDeck(num_decks: u16, dead_cards: []const u8, p1_cards: []const u8, dealer_card: u8) Deck {
        var deck: Deck = undefined;

        for (0..9) |i| deck[i] = num_decks * 4;
        deck[9] = num_decks * 16;

        for (dead_cards) |card| removeCard(&deck, card);

        for (p1_cards) |card| removeCard(&deck, card);

        removeCard(&deck, dealer_card);

        return deck;
    }

    fn removeCard(deck: *Deck, card: u8) void {
        const idx = cardToIndex(card);
        if (deck[idx] > 0) {
            deck[idx] -= 1;
        } else {
            std.debug.print("WARN: Card accounting error, tried to remove {d} from empty slot.\n", .{card});
        }
    }

    fn solveDealer(deck: Deck, val: u8, soft_aces: u8, player_final: u8, hit_soft_17: bool) f32 {
        var curr_val = val;
        var curr_aces = soft_aces;

        while (curr_val > 21 and curr_aces > 0) {
            curr_val -= 10;
            curr_aces -= 1;
        }

        if (curr_val > 21) return 1.0;

        var stands = false;

        if (curr_val > 17) {
            stands = true;
        } else if (curr_val == 17) {
            if (!hit_soft_17) {
                stands = true;
            } else {
                stands = (curr_aces == 0);
            }
        }

        if (stands) {
            if (curr_val > player_final) return -1.0;
            if (curr_val < player_final) return 1.0;
            return 0.0;
        }

        var ev: f32 = 0;
        const total_cards = countCards(deck);

        for (0..10) |card_idx| {
            if (deck[card_idx] == 0) continue;

            const prob = @as(f32, @floatFromInt(deck[card_idx])) / total_cards;
            var next_deck = deck;
            next_deck[card_idx] -= 1;

            const card_val = getCardValue(card_idx);
            const tmp: u8 = if (card_idx == 0) 1 else 0;
            const next_aces = curr_aces + tmp;

            ev += prob * solveDealer(next_deck, curr_val + card_val, next_aces, player_final, hit_soft_17);
        }
        return ev;
    }

    pub fn solve(deck: Deck, val: u8, soft_aces: u8, d_val: u8, d_soft_aces: u8, can_double: bool, hit_soft_17: bool) Result {
        var curr_val = val;
        var curr_aces = soft_aces;

        while (curr_val > 21 and curr_aces > 0) {
            curr_val -= 10;
            curr_aces -= 1;
        }

        if (curr_val > 21) return Result{ .action = .STAY, .ev = -1.0 };

        const stay_ev = solveDealer(deck, d_val, d_soft_aces, curr_val, hit_soft_17);

        var hit_ev: f32 = 0;
        const total_cards = countCards(deck);

        for (0..10) |card_idx| {
            if (deck[card_idx] == 0) continue;

            const prob = @as(f32, @floatFromInt(deck[card_idx])) / total_cards;
            var next_deck = deck;
            next_deck[card_idx] -= 1;

            const card_val = getCardValue(card_idx);
            const tmp: u8 = if (card_idx == 0) 1 else 0;
            const next_aces = curr_aces + tmp;

            const res = solve(next_deck, curr_val + card_val, next_aces, d_val, d_soft_aces, false, hit_soft_17);
            hit_ev += prob * res.ev;
        }

        var double_ev: f32 = -100.0;
        if (can_double) {
            double_ev = 0;
            for (0..10) |card_idx| {
                if (deck[card_idx] == 0) continue;

                const prob = @as(f32, @floatFromInt(deck[card_idx])) / total_cards;
                var next_deck = deck;
                next_deck[card_idx] -= 1;

                const card_val = getCardValue(card_idx);
                var end_val = curr_val + card_val;
                const tmp: u8 = if (card_idx == 0) 1 else 0;
                var end_aces = curr_aces + tmp;

                while (end_val > 21 and end_aces > 0) {
                    end_val -= 10;
                    end_aces -= 1;
                }

                if (end_val > 21) {
                    double_ev += prob * -2.0;
                } else {
                    double_ev += prob * 2.0 * solveDealer(next_deck, d_val, d_soft_aces, end_val, hit_soft_17);
                }
            }
        }

        if (stay_ev >= hit_ev and stay_ev >= double_ev) {
            return Result{ .action = .STAY, .ev = stay_ev };
        } else if (hit_ev >= stay_ev and hit_ev >= double_ev) {
            return Result{ .action = .HIT, .ev = hit_ev };
        } else {
            return Result{ .action = .DOUBLE, .ev = double_ev };
        }
    }
};
