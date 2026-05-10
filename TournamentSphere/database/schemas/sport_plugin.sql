-- Sport Plugin Table
CREATE TABLE sport_plugins (
    id VARCHAR(50) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    rules JSONB NOT NULL,
    ui_components JSONB,
    validations JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    active BOOLEAN DEFAULT TRUE
);

-- Sample Seed Data for Cricket
INSERT INTO sport_plugins (id, name, rules, ui_components, validations) VALUES (
    'cricket',
    'Cricket',
    '{
        "scoringSystem": {
            "runs": {"type": "integer", "min": 0},
            "extras": ["no_ball", "wide", "bye", "leg_bye"],
            "wickets": {"type": "integer", "min": 0, "max": 10}
        },
        "matchDuration": {
            "type": "overs",
            "maxOvers": 50,
            "powerplay": [6, 10, 15]
        },
        "tiebreakers": ["super_over", "bowl_out", "coin_toss"]
    }',
    '{
        "scoringInterface": "cricket_scoring_view",
        "bracketRenderer": "cricket_tournament_bracket",
        "statsDisplay": "cricket_player_stats"
    }',
    '[
        {"field": "team_size", "rule": "min:5,max:11", "errorMessage": "Cricket team must have 5-11 players"},
        {"field": "pitch_type", "rule": "enum:['dry', 'green', 'dusty']", "errorMessage": "Invalid pitch type"}
    ]'
);
