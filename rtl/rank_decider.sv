import poker_pkg::*;

module rank_decider(
    input logic clk,
    input logic rst_n,
    input logic valid,
    input deck_t deck,

    output rank_t rank,
    output card_t[4:0] best_hand,
    output logic done
);

// State machine for controlling the computation of rank
typedef enum logic[2:0] {
    IDLE,
    BUILD,
    SCORE,
    PICK,
    DONE
} calc_state_t;

calc_state_t c_state;
calc_state_t next_c_state;

always_ff @(posedge clk or negedge rst_n) begin // State registers
    if (!rst_n) begin
        c_state <= IDLE;
    end else begin
        c_state <= next_c_state;
    end
end

logic curr_valid;

logic [12:0] rank_mask;
logic [12:0] rank_count [0:2];
logic [3:0] suit_count [0:2];
logic [3:0] straight_high;
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        curr_valid <= 0;
    end else if (c_state == BUILD) begin 
        curr_valid <= valid;
        
        rank_mask <= deck.spades | deck.clubs | deck.hearts | deck.diamonds;
        
        rank_count[12] <= deck.spades[12] + deck.clubs[12] + deck.hearts[12] + deck.diamonds[12];
        rank_count[11] <= deck.spades[11] + deck.clubs[11] + deck.hearts[11] + deck.diamonds[11];
        rank_count[10] <= deck.spades[10] + deck.clubs[10] + deck.hearts[10] + deck.diamonds[10];
        rank_count[9] <= deck.spades[9] + deck.clubs[9] + deck.hearts[9] + deck.diamonds[9];
        rank_count[8] <= deck.spades[8] + deck.clubs[8] + deck.hearts[8] + deck.diamonds[8];
        rank_count[7] <= deck.spades[7] + deck.clubs[7] + deck.hearts[7] + deck.diamonds[7];
        rank_count[6] <= deck.spades[6] + deck.clubs[6] + deck.hearts[6] + deck.diamonds[6];
        rank_count[5] <= deck.spades[5] + deck.clubs[5] + deck.hearts[5] + deck.diamonds[5];
        rank_count[4] <= deck.spades[4] + deck.clubs[4] + deck.hearts[4] + deck.diamonds[4];
        rank_count[3] <= deck.spades[3] + deck.clubs[3] + deck.hearts[3] + deck.diamonds[3];
        rank_count[2] <= deck.spades[2] + deck.clubs[2] + deck.hearts[2] + deck.diamonds[2];
        rank_count[1] <= deck.spades[1] + deck.clubs[1] + deck.hearts[1] + deck.diamonds[1];
        rank_count[0] <= deck.spades[1] + deck.clubs[1] + deck.hearts[1] + deck.diamonds[1];
        
        suit_count[3] <= $countones(deck.diamonds);
        suit_count[2] <= $countones(deck.hearts);
        suit_count[1] <= $countones(deck.spades);
        suit_count[0] <= $countones(deck.clubs);
    end 
end

always_ff @(posedge clk or negedge rst_n) begin 
    if (!rst_n) begin
        done <= 0;
    end else if (c_state == SCORE) begin
        done <= curr_valid;
        
        if (suit_count[3] >= 3'd5 || suit_count[2] >= 3'd5 || suit_count[1] >= 3'd5 || suit_count[0] >= 3'd5) begin
            
        end
    end
end

always_comb begin
    next_c_state = c_state;
    case(c_state)
        IDLE : next_c_state = BUILD;
    endcase
end



endmodule
