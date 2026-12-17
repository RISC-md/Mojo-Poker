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
    bit clubs[12:0];
    bit spades[12:0];
    bit hearts[12:0];
    bit diamonds[12:0];
} deck_t;

// Hand struct
typedef struct packed {
    suits_t suit;
    logic[3:0] card; // 1 = Ace | 13 = King
} card_t;

// Function for altering deck based on hole cards
function automatic void deck_after_hand(ref deck_t deck, card_t card);
    if (card.suit == CLUBS) begin 
        deck.clubs[card.card-1] = 1;
    end else if (card.suit == SPADES) begin 
        deck.spades[card.card-1] = 1;
    end else if (card.suit == HEARTS) begin 
        deck.hearts[card.card-1] = 1;
    end else if (card.suit == DIAMONDS) begin 
        deck.diamonds[card.card-1] = 1;
    end
endfunction