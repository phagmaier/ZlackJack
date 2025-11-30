# ZlackJack (Zig BlackJack Solver)

A high-performance, combinatorial Blackjack solver written in Zig.

This tool calculates the **mathematically optimal move** and the **exact Expected Value (EV)** for any given hand against any dealer upcard. Unlike Monte Carlo simulations which approximate results, this solver recursively traverses the game tree to provide precise probabilities based on the remaining cards in the deck.

## Features

* **Exact Precision:** Uses recursive Expectimax to calculate EV down to the floating-point limit.
* **Card Counting Support:** Allows you to input "dead cards" (cards already burned or seen) to solve for specific deck compositions.
* **Configurable Rules:**
    * Set any number of decks (1, 6, 8, etc.).
    * Toggle Dealer "Hit on Soft 17" (H17/S17).
* **High Performance:** Written in low-level Zig with aggressive optimization strategies.

## ⚠️ Current Limitations

* **Splitting:** Logic for splitting pairs is **not yet implemented**.
    * *Note: The solver handles Hitting, Standing, and Doubling Down perfectly.*

## Prerequisites

* **Zig Compiler:** Version `0.15.x` (Bleeding Edge) or compatible.

## Usage

### 1. Configure the Hand
Create a JSON file (e.g., `input.json`) defining the game state:

```json
{
  "p1": [1, 6],          // Player Hand (e.g., Ace, Six = Soft 17)
  "decks": 6,            // Number of decks in the shoe
  "dealer": 10,          // Dealer Upcard (e.g., 10)
  "dead": [10, 10, 5],   // Cards already removed/seen from the deck
  "softSeventeen": false // false = Dealer Stands on Soft 17; true = Hits
}
