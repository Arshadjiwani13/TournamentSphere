-- Tournament Table
CREATE TABLE tournaments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    sport_id VARCHAR(50) REFERENCES sport_plugins(id),
    organizer_id UUID REFERENCES users(id),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    location JSONB,
    format VARCHAR(50) NOT NULL, -- KNOCKOUT, ROUND_ROBIN, etc.
    participants JSONB,
    matches JSONB,
    rules JSONB,
    sponsors JSONB,
    status VARCHAR(50) DEFAULT 'DRAFT',
    visibility VARCHAR(50) DEFAULT 'PUBLIC',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Geospatial index for location-based queries
CREATE INDEX idx_tournament_location ON tournaments USING GIST (
    (location->'coordinates')::point
);

-- Tournament status index
CREATE INDEX idx_tournament_status ON tournaments(status);

-- Trigger to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_tournament_modified_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_tournament_modtime
BEFORE UPDATE ON tournaments
FOR EACH ROW
EXECUTE FUNCTION update_tournament_modified_column();
