from PIL import Image, ImageDraw, ImageFont
import os

def create_placeholder(filename, text, color):
    img = Image.new('RGB', (300, 180), color)
    draw = ImageDraw.Draw(img)
    
    # Use a default font
    try:
        font = ImageFont.truetype("/Library/Fonts/Arial.ttf", 20)
    except IOError:
        font = ImageFont.load_default()
    
    # Get text size
    text_width, text_height = draw.textsize(text, font=font)
    
    # Calculate position to center the text
    position = ((300 - text_width) / 2, (180 - text_height) / 2)
    
    # Draw text
    draw.text(position, text, fill=(0, 0, 0), font=font)
    
    # Save image
    img.save(os.path.join('/Users/arshadjiwani/CascadeProjects/TournamentSphere/frontend/assets/images', filename))

# Create placeholder images
create_placeholder('football_tournament.jpg', 'Football Tournament', (173, 216, 230))  # Light Blue
create_placeholder('basketball_tournament.jpg', 'Basketball Tournament', (144, 238, 144))  # Light Green
create_placeholder('tennis_tournament.jpg', 'Tennis Tournament', (255, 255, 224))  # Light Yellow
create_placeholder('national_football.jpg', 'National Tournament', (255, 182, 193))  # Light Pink
create_placeholder('international_basketball.jpg', 'International Tournament', (224, 255, 255))  # Light Cyan
create_placeholder('world_tennis.jpg', 'World Tournament', (230, 230, 250))  # Lavender

print("Placeholder images created successfully!")
