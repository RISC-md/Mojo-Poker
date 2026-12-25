import poker_pkg::*;

module rank_decider(
    input logic clk,
    input logic rst_n,
    input logic valid,
    input deck_t deck,

    output rank_t rank,
    output logic[4:0][3:0] best_five,
    output logic done
);

logic[2:0] curr_valid;

logic [12:0] rank_mask;
logic [12:0][2:0] rank_count;
logic [3:0] suit_count;
logic [9:0] category_mask;
logic [12:0] pair_mask;
logic [12:0] trip_mask;
logic [12:0] quad_mask;
logic [12:0] straight_mask;
logic [12:0] straight_flush_mask;
suits_t flush_suit;

// Pipeline Stage 1: Build masks, count how many of a card are avaliable and see if there are 5 or more of the same suit
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        curr_valid[0] <= 0;
    end else begin
        curr_valid[0] <= valid;

        rank_mask <= deck.spades | deck.clubs | deck.hearts | deck.diamonds; // Get all unique avaliable cards
        
        // Get the how many of a unique card is avaliable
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
        
        // Pruning the $countones as doing so reduces logic levels
        suit_count <= {$countones(deck.diamonds) >= 5, $countones(deck.hearts) >= 5, $countones(deck.spades) >= 5, $countones(deck.clubs) >= 5};
    end
end

// Pipeline Stage 2: Compute the easiest categories (high card, pair, trips, quads, straight, flush) from info obtained from the previous stage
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
        if (suit_count[3] || suit_count[2] || suit_count[1] || suit_count[0]) begin
            unique case(1'b1) // Using unique case so make this just 4 seperate registers so its O(1) as only one of them can be true
                suit_count[3] : flush_suit <= DIAMONDS;
                suit_count[2] : flush_suit <= HEARTS;
                suit_count[1] : flush_suit <= SPADES;
                suit_count[0] : flush_suit <= CLUBS;
            endcase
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
        if (category_mask[3] && (category_mask[1] || $countones(trip_mask) > 1)) begin // Full house can either come from a set of trips and pair or 2 trips
            category_mask[6] <= 1; // No need to check overlaps of pairs and trips as they don't overlap in the masks
        end else begin
            category_mask[6] <= 0;
        end

        // Checking for straight flushes
        if (category_mask[4] && category_mask[5]) begin
            for (int i = 11; i >= 4; i--) begin
                if (straight_mask[i] && (deck.spades[i-:5] == '1 || deck.clubs[i-:5] == '1 || deck.diamonds[i-:5] == '1 || deck.hearts[i-:5] == '1)) begin
                    straight_flush_mask[i] <= 1;
                end else begin
                    straight_flush_mask[i] <= 0;
                end
            end
            
            if (straight_mask[3] && ({deck.spades[12], deck.spades[3:0]} == '1 || {deck.clubs[12], deck.clubs[3:0]} == '1 || {deck.diamonds[12], deck.diamonds[3:0]} == '1 || {deck.hearts[12], deck.hearts[3:0]} == '1)) begin
                straight_flush_mask[3] <= 1;
            end else begin
                straight_flush_mask[3] <= 0;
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
                best_five <= {4'd14, 4'd13, 4'd12, 4'd11, 4'd10};
            end
            $countones(straight_flush_mask) > 0 : begin
                rank <= STRAIGHT_FLUSH;
                case(1'b1)
                    straight_flush_mask[11] : best_five <= {4'd13, 4'd12, 4'd11, 4'd10, 4'd9};
                    straight_flush_mask[10] : best_five <= {4'd12, 4'd11, 4'd10, 4'd9, 4'd8};
                    straight_flush_mask[9] : best_five <= {4'd11, 4'd10, 4'd9, 4'd8, 4'd7};
                    straight_flush_mask[8] : best_five <= {4'd10, 4'd9, 4'd8, 4'd7, 4'd6};
                    straight_flush_mask[7] : best_five <= {4'd9, 4'd8, 4'd7, 4'd6, 4'd5};
                    straight_flush_mask[6] : best_five <= {4'd8, 4'd7, 4'd6, 4'd5, 4'd4};
                    straight_flush_mask[5] : best_five <= {4'd7, 4'd6, 4'd5, 4'd4, 4'd3};
                    straight_flush_mask[4] : best_five <= {4'd6, 4'd5, 4'd4, 4'd3, 4'd2};
                    straight_flush_mask[3] : best_five <= {4'd5, 4'd4, 4'd3, 4'd2, 4'd14};
                endcase
            end
            category_mask[7] : begin
                rank <= QUADS;
                
                unique case(1'b1)
                    quad_mask[12] : best_five[4:1] <= {4{4'd14}};
                    quad_mask[11] : best_five[4:1] <= {4{4'd13}};
                    quad_mask[10] : best_five[4:1] <= {4{4'd12}};
                    quad_mask[9] : best_five[4:1] <= {4{4'd11}};
                    quad_mask[8] : best_five[4:1] <= {4{4'd10}};
                    quad_mask[7] : best_five[4:1] <= {4{4'd9}};
                    quad_mask[6] : best_five[4:1] <= {4{4'd8}};
                    quad_mask[5] : best_five[4:1] <= {4{4'd7}};
                    quad_mask[4] : best_five[4:1] <= {4{4'd6}};
                    quad_mask[3] : best_five[4:1] <= {4{4'd5}};
                    quad_mask[2] : best_five[4:1] <= {4{4'd4}};
                    quad_mask[1] : best_five[4:1] <= {4{4'd3}};
                    quad_mask[0] : best_five[4:1] <= {4{4'd2}};
                endcase
                
                // Anytime you see a loop like this (when we do quads, trips, two pair, pair, and high card) its to know if we have ties we can see who wins based off the kickers
                automatic logic found;
                for (int i = 12; i >= 0; i--) begin
                    if (!found && quad_mask[i] != rank_mask[i]) begin
                        best_five[0] <= 4'(i + 2);
                        found = 1;
                    end
                end
            end
            category_mask[6] : begin
                rank <= FULL_HOUSE;
                
                automatic logic first_found;
                automatic logic second_found;
                
                if ($countones(category_mask[3]) > 1) begin
                    for (int i = 12; i >= 0; i--) begin
                        if (!first_found) begin
                            if (trip_mask[i]) begin
                                best_five[4:2] <= {3{4'(i + 2)}};
                                first_found = 1;
                            end
                        end else if (!second_found) begin
                            if (trip_mask[i]) begin
                                best_five[1:0] <= {2{4'(i + 2)}};
                                second_found = 1;
                            end
                        end
                    end
                end else begin
                    for (int i = 12; i >= 0; i--) begin
                        if (!first_found) begin
                            if (trip_mask[i]) begin
                                best_five[4:2] <= {3{4'(i + 2)}};
                                first_found = 1;
                            end
                        end
                    end
                    
                    for (int i = 12; i >= 0; i--) begin
                        if (!second_found) begin
                            if (pair_mask[i]) begin
                                best_five[1:0] <= {3{4'(i + 2)}};
                                second_found = 1;
                            end
                        end
                    end
                end
            end
            category_mask[5] : begin
                rank <= FLUSH;
                
                unique case(flush_suit)
                    DIAMONDS : begin
                        automatic logic[4:0] found;
                        for (int i = 12; i >= 0; i--) begin
                            if (deck.diamonds[i]) begin
                                if (!found[4]) begin
                                    best_five[4] <= 4'(i + 2);
                                    found[4] = 1;
                                end else if (!found[3]) begin
                                    best_five[3] <= 4'(i + 2);
                                    found[3] = 1;
                                end else if (!found[2]) begin
                                    best_five[2] <= 4'(i + 2);
                                    found[2] = 1;
                                end else if (!found[1]) begin
                                    best_five[1] <= 4'(i + 2);
                                    found[1] = 1;
                                end else if (!found[0]) begin
                                    best_five[0] <= 4'(i + 2);
                                    found[0] = 1;
                                end
                            end
                        end
                    end
                    HEARTS : begin
                        automatic logic[4:0] found;
                        for (int i = 12; i >= 0; i--) begin
                            if (deck.hearts[i]) begin
                                if (!found[4]) begin
                                    best_five[4] <= 4'(i + 2);
                                    found[4] = 1;
                                end else if (!found[3]) begin
                                    best_five[3] <= 4'(i + 2);
                                    found[3] = 1;
                                end else if (!found[2]) begin
                                    best_five[2] <= 4'(i + 2);
                                    found[2] = 1;
                                end else if (!found[1]) begin
                                    best_five[1] <= 4'(i + 2);
                                    found[1] = 1;
                                end else if (!found[0]) begin
                                    best_five[0] <= 4'(i + 2);
                                    found[0] = 1;
                                end
                            end
                        end
                    end
                    SPADES : begin
                        automatic logic[4:0] found;
                        for (int i = 12; i >= 0; i--) begin
                            if (deck.spades[i]) begin
                                if (!found[4]) begin
                                    best_five[4] <= 4'(i + 2);
                                    found[4] = 1;
                                end else if (!found[3]) begin
                                    best_five[3] <= 4'(i + 2);
                                    found[3] = 1;
                                end else if (!found[2]) begin
                                    best_five[2] <= 4'(i + 2);
                                    found[2] = 1;
                                end else if (!found[1]) begin
                                    best_five[1] <= 4'(i + 2);
                                    found[1] = 1;
                                end else if (!found[0]) begin
                                    best_five[0] <= 4'(i + 2);
                                    found[0] = 1;
                                end
                            end
                        end
                    end
                    CLUBS : begin
                        automatic logic[4:0] found;
                        for (int i = 12; i >= 0; i--) begin
                            if (deck.clubs[i]) begin
                                if (!found[4]) begin
                                    best_five[4] <= 4'(i + 2);
                                    found[4] = 1;
                                end else if (!found[3]) begin
                                    best_five[3] <= 4'(i + 2);
                                    found[3] = 1;
                                end else if (!found[2]) begin
                                    best_five[2] <= 4'(i + 2);
                                    found[2] = 1;
                                end else if (!found[1]) begin
                                    best_five[1] <= 4'(i + 2);
                                    found[1] = 1;
                                end else if (!found[0]) begin
                                    best_five[0] <= 4'(i + 2);
                                    found[0] = 1;
                                end
                            end
                        end
                    end
                endcase
            end
            category_mask[4] : begin
                rank <= STRAIGHT;
                
                case(1'b1) 
                    straight_mask[12] : best_five <= {4'd14, 4'd13, 4'd12, 4'd11, 4'd10};
                    straight_mask[11] : best_five <= {4'd13, 4'd12, 4'd11, 4'd10, 4'd9};
                    straight_mask[10] : best_five <= {4'd12, 4'd11, 4'd10, 4'd9, 4'd8};
                    straight_mask[9] : best_five <= {4'd11, 4'd10, 4'd9, 4'd8, 4'd7};
                    straight_mask[8] : best_five <= {4'd10, 4'd9, 4'd8, 4'd7, 4'd6};
                    straight_mask[7] : best_five <= {4'd9, 4'd8, 4'd7, 4'd6, 4'd5};
                    straight_mask[6] : best_five <= {4'd8, 4'd7, 4'd6, 4'd5, 4'd4};
                    straight_mask[5] : best_five <= {4'd7, 4'd6, 4'd5, 4'd4, 4'd3};
                    straight_mask[4] : best_five <= {4'd6, 4'd5, 4'd4, 4'd3, 4'd2};
                    straight_mask[3] : best_five <= {4'd5, 4'd4, 4'd3, 4'd2, 4'd14};
                endcase
            end
            category_mask[3] : begin
                rank <= TRIPS;
                
                case(1'b1)
                    trip_mask[12] : best_five[4:2] <= {3{4'd14}};
                    trip_mask[11] : best_five[4:2] <= {3{4'd13}};
                    trip_mask[10] : best_five[4:2] <= {3{4'd12}};
                    trip_mask[9] : best_five[4:2] <= {3{4'd11}};
                    trip_mask[8] : best_five[4:2] <= {3{4'd10}};
                    trip_mask[7] : best_five[4:2] <= {3{4'd9}};
                    trip_mask[6] : best_five[4:2] <= {3{4'd8}};
                    trip_mask[5] : best_five[4:2] <= {3{4'd7}};
                    trip_mask[4] : best_five[4:2] <= {3{4'd6}};
                    trip_mask[3] : best_five[4:2] <= {3{4'd5}};
                    trip_mask[2] : best_five[4:2] <= {3{4'd4}};
                    trip_mask[1] : best_five[4:2] <= {3{4'd3}};
                    trip_mask[0] : best_five[4:2] <= {3{4'd2}};
                endcase
                
                automatic logic[1:0] found;
                
                for (int i = 12; i >= 0; i--) begin
                    if (trip_mask[i] != rank_mask[i]) begin
                        if (!found[1]) begin
                            best_five[1] <= 4'(i + 2);
                            found[1] = 1;
                        end else if (!found[0]) begin
                            best_five[0] <= 4'(i + 2);
                            found[0] = 1;
                        end
                    end
                end
            end
            category_mask[2] : begin
                rank <= TWO_PAIR;
                
                automatic logic first_found;
                automatic logic second_found;
                
                for (int i = 12; i >= 0; i--) begin
                    if (pair_mask[i]) begin
                        if (!first_found) begin
                            best_five[4:3] <= {2{4'(i + 2)}};
                            first_found = 1;
                        end else if (!second_found) begin
                            best_five[2:1] <= {2{4'(i + 2)}};
                            second_found = 1;
                        end
                    end
                end
                
                automatic logic found;
                for (int i = 12; i >= 0; i--) begin
                    if (pair_mask[i] != rank_mask[i] && !found) begin
                        best_five[0] <= 4'(i + 2);
                        found = 1;
                    end
                end
            end
            category_mask[1] : begin
                rank <= PAIR;
                
                case(1'b1)
                    pair_mask[12] : best_five[4:3] <= {2{4'd14}};
                    pair_mask[11] : best_five[4:3] <= {2{4'd13}};
                    pair_mask[10] : best_five[4:3] <= {2{4'd12}};
                    pair_mask[9] : best_five[4:3] <= {2{4'd11}};
                    pair_mask[8] : best_five[4:3] <= {2{4'd10}};
                    pair_mask[7] : best_five[4:3] <= {2{4'd9}};
                    pair_mask[6] : best_five[4:3] <= {2{4'd8}};
                    pair_mask[5] : best_five[4:3] <= {2{4'd7}};
                    pair_mask[4] : best_five[4:3] <= {2{4'd6}};
                    pair_mask[3] : best_five[4:3] <= {2{4'd5}};
                    pair_mask[2] : best_five[4:3] <= {2{4'd4}};
                    pair_mask[1] : best_five[4:3] <= {2{4'd3}};
                    pair_mask[0] : best_five[4:3] <= {2{4'd2}};
                endcase
                
                automatic logic[2:0] found;
                for (int i = 12; i >= 0; i--) begin
                    if (pair_mask[i] != rank_mask[i]) begin
                        if (!found[2]) begin
                            best_five[2] <= 4'(i + 2);
                            found[2] = 1;
                        end else if (!found[1]) begin
                            best_five[1] <= 4'(i + 2);
                            found[1] = 1;
                        end else if (!found[0]) begin
                            best_five[0] <= 4'(i + 2);
                            found[0] = 1;
                        end
                    end
                end
                
            end
            default : begin
                rank <= HIGH_CARD;
                
                automatic logic[4:0] found;
                for (int i = 12; i >= 0; i--) begin
                    if (rank_mask[i]) begin
                        if (!found[4]) begin
                            best_five[4] <= rank_mask[i];
                            found[4] = 1;
                        end else if (!found[3]) begin
                            best_five[3] <= rank_mask[i];
                            found[3] = 1;
                        end else if (!found[2]) begin
                            best_five[2] <= rank_mask[i];
                            found[2] = 1;
                        end else if (!found[1]) begin
                            best_five[1] <= rank_mask[i];
                            found[1] = 1;
                        end else if (!found[0]) begin
                            best_five[0] <= rank_mask[i];
                            found[0] = 1;
                        end
                    end
                end
            end
        endcase
    end
end

endmodule
