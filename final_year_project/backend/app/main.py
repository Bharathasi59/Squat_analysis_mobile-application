from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.chat_router import router as chat_router
from app.live_router import router as live_router
from app.video_router import router as video_router

app = FastAPI(title="Fitness Rehab AI Backend")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(chat_router, prefix="/chat")
app.include_router(live_router, prefix="/live")
app.include_router(video_router, prefix="/upload")


@app.get("/")
def root():
    return {"status": "Backend running"}