import os
import random

# Set the directory containing the images
directory = "./images"  # Change this to your folder path

# Allowed image extensions
image_extensions = {".jpg", ".jpeg", ".png", ".gif", ".bmp", ".tiff"}

# Get all image files in the directory
images = [f for f in os.listdir(directory) if os.path.splitext(f)[1].lower() in image_extensions]

# Shuffle the images randomly
random.shuffle(images)

# Rename images in shuffled order
for index, filename in enumerate(images, start=0):
    ext = os.path.splitext(filename)[1]  # Keep original extension
    new_name = f"{index}{ext}"  # Example: 1.png, 2.jpg, 3.jpeg
    old_path = os.path.join(directory, filename)
    new_path = os.path.join(directory, new_name)

    os.rename(old_path, new_path)
    print(f"Renamed: {filename} -> {new_name}")

print("Shuffling and renaming completed!")
