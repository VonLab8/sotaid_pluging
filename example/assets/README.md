# Sample Document for Facematch Verification

This folder contains the sample document image used for facematch verification testing.

## File: sample_document.png

### Requirements:
- **Format**: PNG
- **Content**: Identity document with a clear face photo
- **Size**: Recommended 1024x1024 pixels or similar aspect ratio
- **File size**: Under 10MB

### How to add your own sample document:

1. **Replace the placeholder**: Delete the current `sample_document.png` file
2. **Add your image**: Place your PNG image in this folder with the name `sample_document.png`
3. **Test the app**: Run the face verification demo to test with your image

### Example use cases:
- **Passport photo**: Clear photo from a passport
- **ID card**: Driver's license or national ID with face
- **Profile photo**: High-quality headshot

### Important notes:
- The image should contain a clear, well-lit face
- Avoid blurry or low-resolution images
- Ensure the face is clearly visible and not obscured
- The image will be used as the reference document for face matching

### Fallback behavior:
If no image is found in assets, the app will create a simple 1x1 PNG as a fallback for testing purposes.
