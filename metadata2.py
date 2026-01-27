import os
import json
import random
import cv2
import numpy as np
from PIL import Image
from colorthief import ColorThief
from deepface import DeepFace
from mtcnn import MTCNN
import torch
from ultralytics import YOLO

# Load YOLO model (for clothing & hairstyle detection)
model = YOLO("yolov8m.pt")  # Pre-trained YOLOv8 model

# Set directories
image_directory = "./images"
metadata_directory = "./metadata"
os.makedirs(metadata_directory, exist_ok=True)

# Image extensions
image_extensions = {".jpg", ".jpeg", ".png"}

# Load images
images = [f for f in os.listdir(image_directory) if os.path.splitext(f)[1].lower() in image_extensions]

# Shuffle images (optional)
random.shuffle(images)

# Predefined rarity levels
rarity_levels = ["Common", "Uncommon", "Rare", "Epic", "Legendary"]

# Predefined factions & roles (Can be customized)
factions = ["Crypto Nomads", "Byte Rebels", "Blockchain Syndicate"]
roles = ["Hacker", "Trader", "Data Broker", "Code Warrior"]
locations = ["Neon Market", "Dark Alley", "Cyber HQ"]
catchphrases = [
    "Code is law, and I am the judge.",
    "Decentralized and dangerous.",
    "Hack the planet.",
    "Encrypted and untouchable.",
    "The house always wins.",
    "Stay in the shadows.",
    "Trust the chain, not the system.",
    "One step ahead, always.",
    "Adapt or perish.",
    "Play the long game.",
    "Fortune favors the brave.",
    "No risk, no reward.",
    "GM",
]

# Function to get dominant color (Convert to HEX format)
def get_dominant_color(image_path):
    color_thief = ColorThief(image_path)
    rgb_color = color_thief.get_color(quality=1)
    return "#{:02x}{:02x}{:02x}".format(rgb_color[0], rgb_color[1], rgb_color[2])  # Convert to HEX

# Function to detect scene type (Placeholder for AI model)
def detect_scene():
    scene_classes = ["Nerdie City", "Safehouse", "Cyber HQ", "AI Underworld"]
    return random.choice(scene_classes)

# Function to detect objects (clothing, accessories)
def detect_objects(image_path):
    img = Image.open(image_path)
    results = model(img)  # Corrected YOLO syntax

    detected_objects = []
    for result in results:
        for box in result.boxes.data:
            x, y, w, h, conf, cls = box.tolist()
            label = model.names[int(cls)]
            detected_objects.append(label)

    return ", ".join(set(detected_objects))  # Convert list to comma-separated string

# Function to generate AI-Driven Crypto Portfolio trait
def generate_crypto_portfolio_trait():
    crypto_portfolio_levels = [
        "HODL Bot",
        "Algorithmic Trader",
        "DeFi Strategist",
        "AI Whale",
        "Crypto Oracle"
    ]
    return random.choice(crypto_portfolio_levels)

# Generate metadata for each image
for index, filename in enumerate(images, start=0):
    image_path = os.path.join(image_directory, filename)
    ext = os.path.splitext(filename)[1]

    # Load image
    img = Image.open(image_path)
    width, height = img.size

    # Get attributes
    dominant_color = get_dominant_color(image_path)
    detected_objects = detect_objects(image_path)
    scene = detect_scene()
    crypto_portfolio = generate_crypto_portfolio_trait()

    # Assign rarity based on detected objects
    rarity_index = min(len(set(detected_objects.split(", "))), len(rarity_levels) - 1)
    rarity = rarity_levels[rarity_index]

    # Assign faction, role, and catchphrase randomly
    faction = random.choice(factions)
    role = random.choice(roles)
    location = random.choice(locations)
    catchphrase = random.choice(catchphrases)

    # Metadata structure
    metadata = {
        "name": f"Nerdie Blaq NFT #{index}",
        "description": "A unique character from the Nerdie Syndicate underground.",
        "image": f"https://ipfs.io/ipfs/bafybeicrrpu2jv7mageglwo7bgsq6ii3raujko3joyiehbctr5uf3riyoi/{index}{ext}",
        "attributes": [
            {"trait_type": "Rarity", "value": rarity},
            {"trait_type": "Faction", "value": faction},
            {"trait_type": "Reputation", "value": "Elite"},
            {"trait_type": "Role in Nerdie City", "value": role},
            {"trait_type": "Location", "value": location},
            {"trait_type": "Catchphrase", "value": catchphrase},
            {"trait_type": "AI-Driven Crypto Portfolio", "value": crypto_portfolio},
            {"trait_type": "Scene", "value": scene},
            {"trait_type": "Detected Objects", "value": detected_objects},  # Now a string, not an array
            {"trait_type": "Dominant Color", "value": dominant_color}  # Now in HEX format
        ]
    }

    # Save metadata
    metadata_path = os.path.join(metadata_directory, f"{index}.json")
    with open(metadata_path, "w") as json_file:
        json.dump(metadata, json_file, indent=4)

    print(f"Generated metadata: {metadata_path}")

print("✅ NFT Metadata Generation Completed!")
