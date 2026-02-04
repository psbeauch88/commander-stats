// Usage: node import-deck.js "https://www.moxfield.com/decks/YOUR_DECK_ID" "PLAYER_UUID"

require('dotenv').config({ path: '../.env' });
const axios = require('axios'); 
const { createClient } = require('@supabase/supabase-js');

// 1. Setup Supabase Client
const supabaseUrl = process.env.SUPABASE_URL;
const supabaseKey = process.env.SUPABASE_SERVICE_KEY; // Use Service Role key to bypass RLS if needed
const supabase = createClient(supabaseUrl, supabaseKey);

// 2. Parse Command Line Arguments
const deckUrl = process.argv[2];
const playerId = process.argv[3];

if (!deckUrl || !playerId) {
    console.error("Usage: node import-deck.js <MOXFIELD_URL> <PLAYER_ID>");
    process.exit(1);
}

// Helper: Extract Deck ID from URL
function getMoxfieldId(url) {
    const parts = url.split('/');
    // Handles https://www.moxfield.com/decks/M8j...
    return parts[parts.length - 1];
}

async function importDeck() {
    const moxfieldId = getMoxfieldId(deckUrl);
    console.log(`🔍 Fetching data for Deck ID: ${moxfieldId}...`);

    try {
        // 3. Hit Moxfield Public API
        // Note: Moxfield's API is undocumented but stable.
        const response = await axios.get(`https://api.moxfield.com/v2/decks/all/${moxfieldId}`);
        const deckData = response.data;

        // 4. Extract Key Stats
        const deckName = deckData.name;
        const commanders = Object.values(deckData.commanders).map(c => c.name);
        const colors = deckData.colors; // Returns array like ['U', 'R']
        
        // Bonus: Calculate estimated price (Paper)
        // Moxfield returns prices in the object, usually under 'prices' or 'tokens' logic, 
        // strictly speaking we might need to sum the mainboard, but for MVP we take the cached total if available
        // or just ignore price for now to keep script simple.

        console.log(`✅ Found Deck: "${deckName}"`);
        console.log(`   Commanders: ${commanders.join(' + ')}`);
        console.log(`   Colors: ${colors.join('')}`);

        // 5. Insert into Supabase
        const { data, error } = await supabase
            .from('decks')
            .insert([
                {
                    player_id: playerId,
                    name: deckName,
                    moxfield_url: deckUrl,
                    commander_names: commanders,
                    color_identity: colors,
                    is_retired: false
                }
            ])
            .select();

        if (error) throw error;

        console.log(`🎉 Success! Deck saved with ID: ${data[0].id}`);

    } catch (err) {
        console.error("❌ Error importing deck:", err.message);
        if (err.response) {
            console.error("API Response:", err.response.status, err.response.statusText);
        }
    }
}

importDeck();
