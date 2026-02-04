-- 1. Enable UUID extension (Standard for modern IDs)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ==========================================
-- A. IDENTITY & GROUPS
-- ==========================================

-- Users: The actual human beings logging into the app.
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email TEXT UNIQUE NOT NULL,
    username TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Playgroups: The container for games.
CREATE TABLE playgroups (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    owner_id UUID REFERENCES users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    invite_code VARCHAR(10) UNIQUE, -- For sharing: "Join my group using code XYZ"
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Players: The "Shadow" concept.
-- A 'Player' exists in a group regardless of whether they have a User account.
CREATE TABLE players (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    playgroup_id UUID REFERENCES playgroups(id) ON DELETE CASCADE,
    name TEXT NOT NULL, -- e.g., "Steve"
    
    -- The "Claim Profile" Link:
    -- If NULL, this is a "shadow player" (just stats).
    -- If NOT NULL, a real User has claimed this history.
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraint: Prevent duplicate names within a single group to avoid confusion
    UNIQUE(playgroup_id, name)
);

-- ==========================================
-- B. METADATA (DECKS)
-- ==========================================

CREATE TABLE decks (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    player_id UUID REFERENCES players(id) ON DELETE CASCADE,
    
    name TEXT NOT NULL,
    moxfield_url TEXT, 
    
    -- Postgres Arrays are perfect for MTG data
    commander_names TEXT[], -- Array: ["Partner A", "Partner B"]
    color_identity TEXT[],  -- Array: ["U", "R"] for Izzet
    
    is_retired BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ==========================================
-- C. GAMEPLAY DATA
-- ==========================================

CREATE TABLE games (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    playgroup_id UUID REFERENCES playgroups(id) ON DELETE CASCADE,
    
    -- When the game actually happened
    date_played TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Metadata useful for "Vibe Checks"
    duration_seconds INT, 
    turn_count INT,
    
    -- Optional: Free text notes
    notes TEXT
);

CREATE TABLE game_participants (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    game_id UUID REFERENCES games(id) ON DELETE CASCADE,
    player_id UUID REFERENCES players(id) ON DELETE CASCADE,
    deck_id UUID REFERENCES decks(id) ON DELETE SET NULL,
    
    -- The Outcome
    is_winner BOOLEAN DEFAULT FALSE,
    turn_order INT, -- 1, 2, 3, 4
    
    -- The "Narrative" stats (The Moneyball differentiator)
    did_kingmake BOOLEAN DEFAULT FALSE, -- Did they decide who won?
    was_arch_enemy BOOLEAN DEFAULT FALSE, -- Did the table team up on them?
    
    -- Constraint: A player can't play the same game twice
    UNIQUE(game_id, player_id)
);

-- ==========================================
-- D. INDEXES (For Performance)
-- ==========================================

CREATE INDEX idx_decks_player ON decks(player_id);
CREATE INDEX idx_games_playgroup ON games(playgroup_id);
CREATE INDEX idx_participants_game ON game_participants(game_id);
CREATE INDEX idx_participants_player ON game_participants(player_id);
CREATE INDEX idx_participants_deck ON game_participants(deck_id);