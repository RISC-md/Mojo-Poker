#include "Vrank_decider.h"
#include "verilated.h"
#include "verilated_vcd_c.h"
#include <vector>
#include <bitset>
#include <cstdio>
#include <cstdint>
#include <array>

using namespace std;

Vrank_decider* dut;
VerilatedVcdC* trace;
vluint64_t sim_time = 0;

struct Deck {
    static constexpr size_t WIDTH = 13;
    
    bitset<WIDTH> clubs;
    bitset<WIDTH> spades;
    bitset<WIDTH> hearts;
    bitset<WIDTH> diamonds;
    
    QData pack() const {
        return (static_cast<QData>(clubs.to_ullong()) << (3 * WIDTH)) |
               (static_cast<QData>(spades.to_ullong()) << (2 * WIDTH)) |
               (static_cast<QData>(hearts.to_ullong()) << WIDTH) |
               (static_cast<QData>(diamonds.to_ullong()) << 0);
    }
    
    void clear() {
        clubs.reset();
        spades.reset();
        hearts.reset();
        diamonds.reset();
    }
};

enum Suit {
    CLUBS,
    SPADES,
    HEARTS,
    DIAMONDS
};

enum Face {
    TWO,
    THREE,
    FOUR,
    FIVE,
    SIX,
    SEVEN,
    EIGHT,
    NINE,
    TEN,
    J,
    Q,
    K,
    A
};

Deck deck;
constexpr array<const char*, 10> RANKS = {"HIGH_CARD", "PAIR", "TWO_PAIR", "TRIPS", "STRAIGHT", "FLUSH", "FULL_HOUSE", "QUADS", "STRAIGHT_FLUSH", "ROYAL_FLUSH"};

void tick() {
    dut->clk = 0;
    dut->eval();
    trace->dump(sim_time++);
    dut->clk = 1;
    dut->eval();
    trace->dump(sim_time++);
}

void reset_n() {
    dut->rst_n = 0;
    dut->valid = 0;
    
    deck.clear();
    dut->deck = deck.pack();
    
    for (int i = 0; i < 3; i++) {
        tick();
    }
    
    dut->rst_n = 1;
}

void removeCard(Suit suit, Face value) {
    switch(suit) {
        case CLUBS:
            deck.clubs.set(value);
            break;
        case SPADES:
            deck.spades.set(value);
            break;
        case HEARTS:
            deck.hearts.set(value);
            break;
        case DIAMONDS:
            deck.diamonds.set(value);
            break;
    }
}

uint8_t get_card(IData raw, int slot) {
    return (raw >> (slot * 4)) & 0xF;
}

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Verilated::traceEverOn(true);
    
    dut = new Vrank_decider;
    trace = new VerilatedVcdC;
    dut->trace(trace, 5);
    trace->open("rank_decider.vcd");
    reset_n();
    
    removeCard(CLUBS, A);
    removeCard(CLUBS, K);
    removeCard(CLUBS, J);
    removeCard(HEARTS, Q);
    removeCard(SPADES, NINE);
    removeCard(DIAMONDS, A);
    removeCard(SPADES, TWO);
    
    dut->deck = deck.pack();
    tick();
    dut->valid = 1;
    for (int i = 0; i < 10; i++) {
        printf("card1=%u, card2=%u, card3=%u, card4=%u, card5=%u, rank=%s\n", get_card(dut->best_five, 4), get_card(dut->best_five, 3), get_card(dut->best_five, 2),
               get_card(dut->best_five, 1), get_card(dut->best_five, 0), RANKS[dut->rank]);
        tick();
    }
    
    trace->close();
    dut->final();
    delete dut;
    delete trace;
    return 0;
}