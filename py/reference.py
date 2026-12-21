# golden
from pathlib import Path
import cv2

py_dir = Path(__file__).resolve().parent
img = cv2.imread(str(py_dir / "input.jpg"), cv2.IMREAD_GRAYSCALE)
assert img is not None, f"Failed to read {py_dir / 'input.jpg'}"

gx = cv2.Sobel(img, cv2.CV_64F, 1, 0, ksize=3)
gy = cv2.Sobel(img, cv2.CV_64F, 0, 1, ksize=3)
mag = cv2.convertScaleAbs(cv2.magnitude(gx, gy))

cv2.imwrite(str(py_dir / "reference.jpg"), mag)
