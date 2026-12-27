# `poker_pkg.sv Package` **(SUBJECT TO CHANGE!!!!)**

This package holds shared structures and functions that will be used throughout the program.

## Packed structures

### `deck_t`
This structure allows for a deck's cards to be accessed by fields indicating suits. It stores them all as bitmasks.

Each field is a vector of length 13 that houses 13 unique faces but each field represents a suit.

#### Fields for `deck_t`
- `logic[12:0] clubs` (Bitmask for field for clubs in deck)
- `logic[12:0] spades` (Bitmask for field for spades in deck)
- `logic[12:0] hearts` (Bitmask for field for hearts in deck)
- `logic[12:0] diamonds` (Bitmask for field for diamonds in deck)

### `card_t`
This structure represents a given card with fields that indicate the suit and the face of the card.

#### Fields for `card_t`
- `suits_t suit` (Indicates the suit of a card, `suits_t` type ellaborated on below)
- `logic[3:0] card` (Face value of the card, Ace=14)

## Enums

### `suits_t`
This enum is the representation of the suits a card can take on.

#### Enums of `suits_t`
- CLUBS (2'd0)
- SPADES (2'd1)
- HEARTS (2'd2)
- DIAMONDS (2'd3)

### `rank_t`
This enum is the representation of the ranks a given 5 cards can take on.

#### Enums of `rank_t`
- HIGH_CARD (4'd0)
- PAIR (4'd1)
- TWO_PAIR (4'd2)
- TRIPS (4'd3)
- STRAIGHT (4'd4)
- FLUSH (4'd5)
- FULL_HOUSE (4'd6)
- QUADS (4'd7)
- STRAIGHT_FLUSH (4'd8)
- ROYAL_FLUSH (4'd9)

## Functions

### `automatic deck_t deck_after_hand(deck_t deck, card_t card)`

This function takes in a deck and a hand. It tells the bit of the parameter deck that corresponds to the parameter card to be hot. It returns the altered deck.
