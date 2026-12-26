package poker_pkg; // Package for shared structures and functions used

// Suit enum
typedef enum logic[1:0] {
    CLUBS,
    SPADES,
    HEARTS,
    DIAMONDS
} suits_t;

// Deck struct, bitmask used; 0 = unused | 1 = used
typedef struct packed {
    logic [12:0] clubs;
    logic [12:0] spades;
    logic [12:0] hearts;
    logic [12:0] diamonds;
} deck_t;

// Hand struct
typedef struct packed {
    suits_t suit;
    logic[3:0] card; // 2 -> A
} card_t;

// Hand ranks
typedef enum logic[3:0] {
    HIGH_CARD,
    PAIR,
    TWO_PAIR,
    TRIPS,
    STRAIGHT,
    FLUSH,
    FULL_HOUSE,
    QUADS,
    STRAIGHT_FLUSH,
    ROYAL_FLUSH
} rank_t;

// Function for altering deck based on hole cards
function automatic deck_t deck_after_hand(deck_t deck, card_t card);
    if (card.suit == CLUBS) begin 
        deck.clubs[card.card-2] = 1;
    end else if (card.suit == SPADES) begin 
        deck.spades[card.card-2] = 1;
    end else if (card.suit == HEARTS) begin 
        deck.hearts[card.card-2] = 1;
    end else if (card.suit == DIAMONDS) begin 
        deck.diamonds[card.card-2] = 1;
    end
    
    return deck;
endfunction

endpackage