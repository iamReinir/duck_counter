import cv2
import os
import numpy as np
from ultralytics import YOLO
from flask import Flask, Response
from datetime import datetime, timedelta, timezone

# local
from orm import Config, engine
from sqlalchemy.orm import Session
from sqlalchemy import select

# Draw timestamp, UTC + 7 (vietnam)
utc_plus_7 = timezone(timedelta(hours=7))
timestamp = datetime.now(utc_plus_7)

with Session(engine) as database:
    # Camera
    video_url = database.scalars(select(Config).where(Config.config_key == "CAM_URL")).one().config_value
    print("Connecting to video stream {}".format(video_url))
    cap = cv2.VideoCapture(video_url)
    if not cap.isOpened():
        print("Error: Cannot open video url {}".format(video_url))
        exit(1)
    print("Video stream connected!")

    # Metadata
    print("Setting metadata...")
    success, frame = cap.read()
    if not success or frame is None:
        print("Reading first frame failed!")
        exit(1)
    # set frame_width
    frame_width = database.scalars(select(Config).where(Config.config_key == "FRAME_WIDTH")).one_or_none()
    if not frame_width:
        frame_width = Config(
            config_key="FRAME_WIDTH",
            config_value=frame.shape[0],
            created_at=timestamp.isoformat())
        database.add(frame_width)
    else:
        frame_width.config_value = frame.shape[0]
        frame_width.created_at = timestamp.isoformat()
    # set frame_length
    frame_length = database.scalars(select(Config).where(Config.config_key == "FRAME_LENGTH")).one_or_none()
    if not frame_length:
        frame_length = Config(config_key="FRAME_LENGTH", config_value=frame.shape[1])
        database.add(frame_length)
    else:
        frame_length.config_value = frame.shape[1]
        frame_length.created_at = timestamp.isoformat()
    database.commit()

# Video pipe
pipe_path = os.environ.get("CV_OUTPUT")
if not pipe_path or not os.path.exists(pipe_path):
   pipe_path="/tmp/video" # fallback
# pipe_path = "/data/video"
print("Waiting for consumer at {}".format(pipe_path))
pipe = open(pipe_path, "wb")
if not pipe:
    print("Error: Cannot open video pipe {}".format(pipe_path))
    exit(1)
print("Consumer connected!")

# CV model
model_path = os.environ.get("MODEL")
print("Loading model at {}".format(model_path))
model = YOLO(model_path)
if not model:
    print("Error: Cannot open model at path {}".format(model_path))
    exit(1)
print("Model loaded!")
def is_duck(name):
    return name.lower() == 'duck'

print("Processing...")
duck_count = 0
track_memory = {}  # track_id -> last_y
counted_ids = set()


while True:
    success, frame = cap.read()
    if not success:
        break
    if frame is None:
        continue
    results = model(frame)[0]
    line_y = frame.shape[0] // 2
    cv2.line(frame, (0, line_y), (frame.shape[1], line_y), (255, 0, 0), 2)

    for box in results.boxes:
        conf = box.conf[0]
        cls = int(box.cls[0])
        label = model.names[cls]

        
        # Only deal with duck
        # if not is_duck(label) or conf < 0.5:
        #    continue

        # Tracking fallback: use center as pseudo-ID
        x1, y1, x2, y2 = box.xyxy[0].cpu().numpy()
        cx, cy = int((x1 + x2) / 2), int((y1 + y2) / 2)

        # Pseudo ID based on position
        tid = f"{int(cx//20)}_{int(cy//20)}"
        last_cy = track_memory.get(tid, None)

        if last_cy is not None:
            if last_cy < line_y <= cy and tid not in counted_ids:
                duck_count += 1
                counted_ids.add(tid)

        track_memory[tid] = cy

        # Draw bounding box and ID
        label_text = f"{label} {conf:.2f}"
        cv2.putText(frame, label_text, (int(x1), int(y1) - 10),
            cv2.FONT_HERSHEY_SIMPLEX, 0.6, (0, 255, 0), 2)
        cv2.rectangle(frame, (int(x1), int(y1)), (int(x2), int(y2)), (0, 255, 0), 2)
        cv2.circle(frame, (cx, cy), 4, (0, 0, 255), -1)

    # Draw duck counted on the screen
    strf_stamp = timestamp.strftime("%Y-%m-%d %H:%M:%S")
    cv2.putText(frame, f"Ducks Counted: {duck_count}", (20, 40),
                cv2.FONT_HERSHEY_SIMPLEX, 1.2, (0, 255, 255), 2)
    cv2.putText(frame, f"{strf_stamp}", (20, 70), cv2.FONT_HERSHEY_SIMPLEX, 1.2, (255, 255, 255), 1)

    # Gui
    # cv2.imshow("Duck Counter", frame)

    if cv2.waitKey(1) == ord('q'):
        break
    
    # Will need this to set the size
    # print("frame.shape={}\npipe.dtype={}".format(frame.shape,frame.dtype))
    
    pipe.write(frame.tobytes())  # assuming BGR24
    pipe.flush()
print("Exiting...")
cap.release()
cv2.destroyAllWindows()

"""
# MJPEG stream
    ret, buffer = cv2.imencode('.jpg', frame)
    yield (b'--frame\r\n' b'Content-Type: image/jpeg\r\n\r\n' + frame + b'\r\n')

@app.route('/')
def video_feed():
    return Response(generate_frames(), mimetype='multipart/x-mixed-replace; boundary=frame')

app.run(host='0.0.0.0', port=5000)
"""

