import json
import os

import httpx
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel


load_dotenv()

app = FastAPI()

DEEPSEEK_API_KEY = os.getenv("DEEPSEEK_API_KEY")


class ChatRequest(BaseModel):
    message: str

class OrganizeRecordRequest(BaseModel):
    text: str


class OrganizeRecordResponse(BaseModel):
    title: str
    summary: str
    momentType: str
    emotion: str
    keywords: list[str]


@app.get("/")
async def root():
    return {
        "status": "ok",
        "message": "Shiguang Backend is running"
    }


@app.post("/api/ai/chat")
async def chat(request: ChatRequest):

    if not DEEPSEEK_API_KEY:
        raise HTTPException(
            status_code=500,
            detail="DEEPSEEK_API_KEY 未配置"
        )

    headers = {
        "Authorization": f"Bearer {DEEPSEEK_API_KEY}",
        "Content-Type": "application/json"
    }

    payload = {
        "model": "deepseek-chat",
        "messages": [
            {
                "role": "system",
                "content": "你是拾光 App 的 AI 助手，请用简洁、自然的中文回答用户。"
            },
            {
                "role": "user",
                "content": request.message
            }
        ],
        "stream": False
    }

    try:

        async with httpx.AsyncClient(timeout=60.0) as client:

            response = await client.post(
                "https://api.deepseek.com/chat/completions",
                headers=headers,
                json=payload
            )

        response.raise_for_status()

        data = response.json()

        reply = data["choices"][0]["message"]["content"]

        return {
            "success": True,
            "reply": reply
        }

    except httpx.HTTPStatusError as e:

        raise HTTPException(
            status_code=502,
            detail=f"DeepSeek API 返回错误：{e.response.text}"
        )

    except Exception as e:

        raise HTTPException(
            status_code=500,
            detail=f"服务器错误：{str(e)}"
        )


@app.post(
    "/api/records/organize",
    response_model=OrganizeRecordResponse
)
async def organize_record(request: OrganizeRecordRequest):

    if not DEEPSEEK_API_KEY:
        raise HTTPException(
            status_code=500,
            detail="DEEPSEEK_API_KEY 未配置"
        )

    headers = {
        "Authorization": f"Bearer {DEEPSEEK_API_KEY}",
        "Content-Type": "application/json"
    }

    prompt = f"""
你是拾光 App 的成长记录整理助手。

请根据用户原始记录，整理成结构化成长记录。

用户原始记录：
{request.text}

必须只返回 JSON。
不要 Markdown。
不要解释。

格式必须严格为：

{{
  "title": "简短标题",
  "summary": "整理后的成长记录摘要",
  "momentType": "成长里程碑",
  "emotion": "惊喜",
  "keywords": ["关键词1", "关键词2", "关键词3"]
}}
"""

    payload = {
        "model": "deepseek-chat",
        "messages": [
            {
                "role": "system",
                "content": "你是专业的儿童成长记录整理助手。"
            },
            {
                "role": "user",
                "content": prompt
            }
        ],
        "stream": False
    }

    try:

        async with httpx.AsyncClient(timeout=60.0) as client:
            response = await client.post(
                "https://api.deepseek.com/chat/completions",
                headers=headers,
                json=payload
            )

        response.raise_for_status()

        data = response.json()

        raw_content = data["choices"][0]["message"]["content"]

        result = json.loads(raw_content)

        return OrganizeRecordResponse(**result)

    except json.JSONDecodeError:
        raise HTTPException(
            status_code=502,
            detail="AI 返回内容不是合法 JSON"
        )

    except httpx.HTTPStatusError as e:
        raise HTTPException(
            status_code=502,
            detail=e.response.text
        )