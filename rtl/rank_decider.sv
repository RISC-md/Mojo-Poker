import poker_pkg::*;

module rank_decider(
    input logic clk,
    input logic rst_n,
    input logic valid,
    input deck_t deck,

    output rank_t rank,
    output logic[12:0] best_hand,
    output logic done
);

logic[2:0] curr_valid;

logic [12:0] rank_mask;
logic [12:0] rank_count [0:2];
logic [3:0] suit_count [0:2];
logic [9:0] category_mask;
logic [12:0] pair_mask;
logic [12:0] trip_mask;
logic [12:0] quad_mask;
logic [12:0] straight_mask;
logic [12:0] straight_flush_mask;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        curr_valid[0] <= 0;
    end else begin
        curr_valid[0] <= valid;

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
        curr_valid[1] <= 0;
    end else begin
        curr_valid[1] <= curr_valid[0];

        category_mask[0] <= 1; // Automatically set the high card bit

        // Check for pair
        if (rank_count[12] == 2 || rank_count[11] == 2 || rank_count[10] == 2 || rank_count[9] == 2 || rank_count[8] == 2 || rank_count[7] == 2 || rank_count[6] == 2 || rank_count[5] == 2 ||
            rank_count[4] == 2 || rank_count[3] == 2 || rank_count[2] == 2 || rank_count[1] == 2 || rank_count[0] == 2) begin

            // Log every pair in a bit mask for best pair if 1+ opponents has a better pair
            // Also used to decide if there is a two-pair
            for (int i = 0; i <= 12; i++) begin
                if (rank_count[i] == 2) begin
                    pair_mask[i] <= 1;
                end else begin
                    pair_mask[i] <= 0;
                end
            end

            category_mask[1] <= 1;
        end else begin
            category_mask[1] <= 0;
        end

        // Check for trips
        if (rank_count[12] == 3 || rank_count[11] == 3 || rank_count[10] == 3 || rank_count[9] == 3 || rank_count[8] == 3 || rank_count[7] == 3 || rank_count[6] == 3 || rank_count[5] == 3 ||
            rank_count[4] == 3 || rank_count[3] == 3 || rank_count[2] == 3 || rank_count[1] == 3 || rank_count[0] == 3) begin
            
            // Keep track of trips for full house and best trips purposes
            for (int i = 0; i <= 12; i++) begin
                if (rank_count[i] == 3) begin
                    trip_mask[i] <= 1;
                end else begin
                    trip_mask[i] <= 0;
                end
            end
                
            category_mask[3] <= 1;
        end else begin
            category_mask[3] <= 0;
        end

        // Check straight
        case (5'b11111)
            rank_mask[12:8], rank_mask[11:7],
            rank_mask[10:6], rank_mask[9:5],
            rank_mask[8:4], rank_mask[7:3],
            rank_mask[6:2], rank_mask[5:1],
            rank_mask[4:0], {rank_mask[12], rank_mask[3:0]} : begin
                
                // Find the high card of each straight and log it
                for (int i = 12; i >= 4; i--) begin
                    if (rank_mask[i -: 5] == '1) begin
                        straight_mask[i] <= 1;
                    end else begin
                        straight_mask[i] <= 0;
                    end
                end
                
                if ({rank_mask[12], rank_mask[3:0]} == '1) begin
                    straight_mask[3] <= 1;
                end
                
                category_mask[4] <= 1;
            end
            default : category_mask[4] <= 0;
        endcase

        // Check flush
        if (suit_count[3] >= 3'd5 || suit_count[2] >= 3'd5 || suit_count[1] >= 3'd5 || suit_count[0] >= 3'd5) begin
            category_mask[5] <= 1;
        end else begin
            category_mask[5] <= 0;
        end

        // Check quads
        if (rank_count[12] == 4 || rank_count[11] == 4 || rank_count[10] == 4 || rank_count[9] == 4 || rank_count[8] == 4 || rank_count[7] == 4 || rank_count[6] == 4 || rank_count[5] == 4 ||
            rank_count[4] == 4 || rank_count[3] == 4 || rank_count[2] == 4 || rank_count[1] == 4 || rank_count[0] == 4) begin
            
            for (int i = 0; i <= 12; i++) begin
                if (rank_count[i] == 4) begin
                    quad_mask[i] <= 1;
                end else begin
                    quad_mask[i] <= 0;
                end
            end  
            
            category_mask[7] <= 1;
        end else begin
            category_mask[7] <= 0;
        end
    end
end

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        curr_valid[2] <= 0;
    end else begin
        curr_valid[2] <= curr_valid[1];

        // Check for two pair
        if ($countones(pair_mask) > 1) begin
            category_mask[2] <= 1;
        end else begin
            category_mask[2] <= 0;
        end

        // Check for full house
        if (category_mask[1] && category_mask[3]) begin
            category_mask[6] <= 1; // No need to check overlaps of pairs and trips as they don't overlap in the masks
        end else begin
            category_mask[6] <= 0;
        end

        // Checking for straight flushes
        if (category_mask[4] && category_mask[5]) begin
            if (straight_mask > 0) begin
                for (int i = 11; i >= 4; i--) begin
                    if (straight_mask[i] && (deck.spades[i-:5] == '1 || deck.clubs[i-:5] == '1 || deck.diamonds[i-:5] == '1 || deck.hearts[i-:5] == '1)) begin
                        straight_flush_mask[i] <= 1;
                        category_mask[8] <= 1;
                    end else begin
                        straight_flush_mask[i] <= 0;
                    end
                end
                
                if (straight_mask[3] && ({deck.spades[12], deck.spades[3:0]} == '1 || {deck.clubs[12], deck.clubs[3:0]} == '1 || {deck.diamonds[12], deck.diamonds[3:0]} == '1 || {deck.hearts[12], deck.hearts[3:0]} == '1)) begin
                    straight_mask[3] <= 1;
                    category_mask[8] <= 1;
                end
            end else begin
                category_mask[8] <= 0;
            end

            // This is specfic for royal flushes
            if (straight_mask[12] && (deck.spades[12:8] == '1 || deck.clubs[12:8] == '1 || deck.diamonds[12:8] == '1 || deck.hearts[12:8] == '1)) begin
                category_mask[9] <= 1;
            end else begin
                category_mask[9] <= 0;
            end
        end else begin
            category_mask[9:8] <= '0;
        end
    end
end

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        done <= 0;
    end else begin
        done <= curr_valid[2];

        case(1'b1)
            category_mask[9] : begin
                rank <= ROYAL_FLUSH;
                best_hand <= 13'b1111100000000;
            end
            category_mask[8] : begin
                rank <= STRAIGHT_FLUSH;

                case(1'b1)
                    straight_flush_mask[11] : best_hand <= 13'b0111110000000;
                    straight_flush_mask[10] : best_hand <= 13'b0011111000000;
                    straight_flush_mask[9] : best_hand <= 13'b0001111100000;
                    straight_flush_mask[8] : best_hand <= 13'b0000111110000;
                    straight_flush_mask[7] : best_hand <= 13'b0000011111000;
                    straight_flush_mask[6] : best_hand <= 13'b0000001111100;
                    straight_flush_mask[5] : best_hand <= 13'b0000000111110;
                    straight_flush_mask[4] : best_hand <= 13'b0000000011111;
                    straight_flush_mask[3] : best_hand <= 13'b1000000001111;
                endcase
            end
            category_mask[7] : begin
                rank <= QUADS;
                
                case(1'b1)
                    quad_mask[12] : best_hand <= 13'b1000000000000;
                    quad_mask[11] : best_hand <= 13'b0100000000000;
                    quad_mask[10] : best_hand <= 13'b0010000000000;
                    quad_mask[9] : best_hand <= 13'b0001000000000;
                    quad_mask[8] : best_hand <= 13'b0000100000000;
                    quad_mask[7] : best_hand <= 13'b0000010000000;
                    quad_mask[6] : best_hand <= 13'b0000001000000;
                    quad_mask[5] : best_hand <= 13'b0000000100000;
                    quad_mask[4] : best_hand <= 13'b0000000010000;
                    quad_mask[3] : best_hand <= 13'b0000000001000;
                    quad_mask[2] : best_hand <= 13'b0000000000100;
                    quad_mask[1] : best_hand <= 13'b0000000000010;
                    quad_mask[0] : best_hand <= 13'b0000000000001;
                endcase
            end
            category_mask[6] : begin
                rank <= FULL_HOUSE;
                
                // NOTE TO SELF: SHOULD OF ACCOUNTED FOR SUITS, stopping for today too sick for ts :withering-rose:
            end
        endcase
    end
end

endmodule
