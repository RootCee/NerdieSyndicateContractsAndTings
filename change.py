import os

# Set the directory containing the images (change this if needed)
directory = "./images"  # Change to your folder path

# Allowed image extensions
image_extensions = {".jpg", ".jpeg", ".png", ".gif", ".bmp", ".tiff"}

# Get all image files in the directory
images = [f for f in os.listdir(directory) if os.path.splitext(f)[1].lower() in image_extensions]
images.sort()  # Sort to maintain order

# Rename images
for index, filename in enumerate(images, start=0):
    ext = os.path.splitext(filename)[1]  # Get the file extension
    new_name = f"{index}{ext}"  # New filename (e.g., 1.jpg, 2.png)
    old_path = os.path.join(directory, filename)
    new_path = os.path.join(directory, new_name)

    os.rename(old_path, new_path)
    print(f"Renamed: {filename} -> {new_name}")

print("Renaming completed!")
