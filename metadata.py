import os
import json
import random
import cv2
import numpy as np
from PIL import Image
from colorthief import ColorThief
from deepface import DeepFace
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

# Function to get dominant color
def get_dominant_color(image_path):
    color_thief = ColorThief(image_path)
    return color_thief.get_color(quality=1)

# Function to detect scene type
def detect_scene(image_path):
    scene_classes = ["beach", "forest", "city", "indoor", "mountains"]
    return random.choice(scene_classes)  # Placeholder (replace with AI model)

# Function to detect ethnicity
def detect_ethnicity(image_path):
    try:
        analysis = DeepFace.analyze(img_path=image_path, actions=['race'], enforce_detection=False)
        ethnicity = max(analysis[0]["race"], key=analysis[0]["race"].get)
        return ethnicity
    except:
        return "Unknown"

# Function to detect objects (hairstyles, clothing)
def detect_objects(image_path):
    img = Image.open(image_path)
    results = model.predict(img)
    
    detected_objects = []
    for result in results:
        for box in result.boxes.data:
            x, y, w, h, conf, cls = box.tolist()
            label = model.names[int(cls)]
            detected_objects.append(label)
    
    return detected_objects

# Generate metadata for each image
for index, filename in enumerate(images, start=0):
    image_path = os.path.join(image_directory, filename)
    ext = os.path.splitext(filename)[1]

    # Load image
    img = Image.open(image_path)
    width, height = img.size

    # Get attributes
    dominant_color = get_dominant_color(image_path)
    ethnicity = detect_ethnicity(image_path)
    detected_objects = detect_objects(image_path)
    scene = detect_scene(image_path)
    
    # Assign rarity based on the number of unique objects detected
    rarity_index = min(len(set(detected_objects)), len(rarity_levels) - 1)
    rarity = rarity_levels[rarity_index]

    # Metadata structure
    metadata = {
        "name": f"NFT #{index}",
        "description": "A unique NFT from the collection.",
        "image": f"ipfs://your_ipfs_cid/{index}{ext}",
        "attributes": [
            {"trait_type": "Width", "value": width},
            {"trait_type": "Height", "value": height},
            {"trait_type": "Dominant Color", "value": f"rgb{dominant_color}"},
            {"trait_type": "Ethnicity", "value": ethnicity},
            {"trait_type": "Scene", "value": scene},
            {"trait_type": "Detected Objects", "value": detected_objects},
            {"trait_type": "Rarity", "value": rarity}
        ]
    }

    # Save metadata
    metadata_path = os.path.join(metadata_directory, f"{index}.json")
    with open(metadata_path, "w") as json_file:
        json.dump(metadata, json_file, indent=4)

    print(f"Generated metadata: {metadata_path}")

print("NFT Metadata Generation Completed!")
