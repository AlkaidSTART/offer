#!/usr/bin/env python3
"""Collect public job listings from verified official career APIs.

Outputs versioned static JSON files (manifest.json, jobs.json, news.json,
and per-source shards under sources/) for the OfferBird Flutter client.
"""

from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import json
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any

USER_AGENT = (
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
    "AppleWebKit/537.36 (KHTML, like Gecko) "
    "Chrome/124.0.0.0 Safari/537.36"
)

SCHEMA_VERSION = 2
MAX_TEXT_LEN = 800

JOB_TRACKS: list[tuple[str, str]] = [
    ("backend", "后端开发"),
    ("frontend", "前端与客户端"),
    ("ai", "算法与 AI"),
    ("data", "数据与运维安全"),
    ("qa", "测试与质保"),
    ("hardware", "硬件与制造"),
    ("product", "产品与策划"),
    ("design", "设计与美术"),
    ("media", "剪辑与内容传媒"),
    ("ops", "运营与市场"),
    ("sales", "销售与客服"),
    ("admin", "职能与综合"),
]

TRACK_NAME_BY_ID: dict[str, str] = dict(JOB_TRACKS)

_TRACK_RULES: list[tuple[str, re.Pattern[str]]] = [
    (
        "product",
        re.compile(
            r"产品经理|产品专家|产品策划|产品运营经理|策略产品|数据产品|商业化产品|AI产品|游戏策划|数值策划|系统策划|关卡策划|文案策划|项目经理|PMO|\bPM\b|Product Manager",
            re.I,
        ),
    ),
    (
        "media",
        re.compile(
            r"剪辑|后期|视频制作|短视频|编导|导演|摄像|摄影|拍摄|录音|音频|配音|字幕|分镜|动画师|特效师|调色|达芬奇|AE|PR|Premiere|新媒体|自媒体|文案|编辑|记者|采编|主持|主播|直播|场控|播音|传媒|影视|制片|宣发|内容创作|达人",
            re.I,
        ),
    ),
    (
        "design",
        re.compile(
            r"设计|UI|UX|UED|交互|视觉|平面|美工|插画|原画|美术|3D|建模|渲染|动效|包装|工业设计|室内设计|建筑设计|服装设计|空间设计|展陈|品牌设计|体验设计|Designer",
            re.I,
        ),
    ),
    (
        "qa",
        re.compile(
            r"测试|测开|\bQA\b|\bQC\b|质检|质量保障|质量管理|质量工程|品控|验货|Test Engineer|Quality",
            re.I,
        ),
    ),
    (
        "ai",
        re.compile(
            r"算法|大模型|\bLLM\b|AIGC|机器学习|深度学习|自然语言|\bNLP\b|计算机视觉|\bCV\b|推荐系统|搜索算法|语音识别|自动驾驶|具身智能|强化学习|多模态|人工智能|AI工程|AI研发|研究员|科学家|Machine Learning|Algorithm",
            re.I,
        ),
    ),
    (
        "frontend",
        re.compile(
            r"前端|客户端|iOS|Android|安卓|鸿蒙|HarmonyOS|Flutter|React|Vue|Angular|小程序|Web开发|H5|Node\.?js|游戏开发|Unity|Unreal|UE4|UE5|Cocos|引擎开发|图形学|Frontend|Mobile Engineer",
            re.I,
        ),
    ),
    (
        "data",
        re.compile(
            r"数据开发|数据分析|数据挖掘|数据仓库|数仓|大数据|商业分析|\bBI\b|\bDBA\b|数据库|运维|\bSRE\b|DevOps|云计算|网络工程|安全工程|信息安全|网络安全|渗透|风控技术|系统管理员|IT支持|桌面运维|Data Engineer|Data Analyst|Security",
            re.I,
        ),
    ),
    (
        "hardware",
        re.compile(
            r"硬件|嵌入式|单片机|FPGA|芯片|\bIC\b|半导体|电路|PCB|射频|天线|光学|声学|结构工程|机械|机电|自动化|\bPLC\b|机器人|电气|电力|新能源|电池|热管理|材料|化工|工艺|制造|生产|模具|焊接|数控|汽车工程|底盘|三电|通信工程|基站|物联网|IoT|Hardware|Embedded",
            re.I,
        ),
    ),
    (
        "backend",
        re.compile(
            r"后端|服务端|后台|全栈|架构师|基础架构|分布式|中间件|存储研发|内核|编译|Java|Golang|\bGo\b|C\+\+|Python|PHP|Rust|Ruby|\.NET|C#|开发工程师|研发工程师|软件工程师|系统开发|平台开发|应用开发|\bRD\b|\bSDE\b|Backend|Software Engineer",
            re.I,
        ),
    ),
    (
        "sales",
        re.compile(
            r"销售|商务|\bBD\b|大客户|客户经理|客户成功|渠道|招商|地推|电销|网销|售前|售后|客服|服务顾问|顾问|门店|导购|店长|督导|营业员|收银|房产|置业|保险|理财经理|外贸|跨境销售|Sales|Account",
            re.I,
        ),
    ),
    (
        "ops",
        re.compile(
            r"运营|市场|营销|推广|投放|增长|品牌|公关|\bPR\b|活动策划|媒介|广告|SEO|SEM|电商|店铺|直播运营|社群|用户增长|商业化|Marketing|Operation",
            re.I,
        ),
    ),
    (
        "admin",
        re.compile(
            r"人事|\bHR\b|招聘|薪酬|绩效|培训|行政|文员|前台|助理|秘书|总助|财务|会计|出纳|审计|税务|法务|律师|合规|内审|采购|供应链|物流|仓储|计划|跟单|关务|翻译|教师|老师|讲师|教研|教务|辅导员|医生|护士|药师|医药|临床|金融|银行|证券|投行|基金|风控|投资|行研|管理培训生|管培生|储备干部",
            re.I,
        ),
    ),
]


def classify_job(role: str, category: str = "", duties: str = "") -> tuple[str, str]:
    """Classify a job into one of the standard JOB_TRACKS."""
    role_text = role or ""
    cat_text = category or ""
    # Pass 1: match role title first (highest precision)
    for track_id, pattern in _TRACK_RULES:
        if pattern.search(role_text):
            return track_id, TRACK_NAME_BY_ID[track_id]
    # Pass 2: match role + category
    combined = f"{role_text} {cat_text}"
    for track_id, pattern in _TRACK_RULES:
        if pattern.search(combined):
            return track_id, TRACK_NAME_BY_ID[track_id]
    # Pass 3: light fallback using duties snippet
    if duties:
        snippet = duties[:200]
        for track_id, pattern in _TRACK_RULES:
            if pattern.search(snippet):
                return track_id, TRACK_NAME_BY_ID[track_id]
    return "admin", TRACK_NAME_BY_ID["admin"]


def to_index_item(job: dict[str, Any]) -> dict[str, Any]:
    """Strip long JD text fields for lightweight category index shards."""
    return {
        "id": job.get("id", ""),
        "source": job.get("source", ""),
        "sourceName": job.get("sourceName", ""),
        "company": job.get("company", ""),
        "role": job.get("role", ""),
        "city": job.get("city", "全国"),
        "cities": job.get("cities") or [job.get("city", "全国")],
        "kind": job.get("kind", "社招"),
        "category": job.get("category", ""),
        "track": job.get("track", "admin"),
        "trackName": job.get("trackName", TRACK_NAME_BY_ID["admin"]),
        "salary": job.get("salary", ""),
        "url": job.get("url", ""),
        "updatedAt": job.get("updatedAt", ""),
        "hasDetail": bool(job.get("duties") or job.get("requirements")),
    }


def utc_now_iso() -> str:
    return dt.datetime.now(dt.timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")


def clean_text(value: Any, max_len: int = MAX_TEXT_LEN) -> str:
    if not value:
        return ""
    text = str(value).replace("\r\n", "\n").replace("\r", "\n").strip()
    text = re.sub(r"\n{3,}", "\n\n", text)
    if len(text) > max_len:
        return text[: max_len - 1].rstrip() + "…"
    return text


def normalize_city(raw: str) -> str:
    city = raw.strip()
    if not city:
        return "全国"
    city = re.sub(r"(总部|市|特别行政区)$", "", city).strip()
    return city or raw.strip()


def split_cities(raw_items: list[str]) -> list[str]:
    result: list[str] = []
    seen: set[str] = set()
    for item in raw_items:
        for part in re.split(r"[\s,，、/;|]+", item.strip()):
            c = normalize_city(part)
            if c and c not in seen:
                seen.add(c)
                result.append(c)
    return result or ["全国"]


def normalize_date_str(value: Any) -> str:
    if not value:
        return ""
    if isinstance(value, (int, float)) and value > 0:
        ts = value / 1000.0 if value > 1e11 else float(value)
        try:
            return dt.datetime.fromtimestamp(ts, tz=dt.timezone.utc).strftime("%Y-%m-%d")
        except (OSError, OverflowError, ValueError):
            return ""
    s = str(value).strip()
    m = re.search(r"(\d{4})年(\d{1,2})月(\d{1,2})日", s)
    if m:
        return f"{int(m.group(1)):04d}-{int(m.group(2)):02d}-{int(m.group(3)):02d}"
    m = re.search(r"(\d{4})[-/](\d{1,2})[-/](\d{1,2})", s)
    if m:
        return f"{int(m.group(1)):04d}-{int(m.group(2)):02d}-{int(m.group(3)):02d}"
    return ""


def http_text(
    url: str,
    *,
    method: str = "GET",
    data: bytes | None = None,
    headers: dict[str, str] | None = None,
    timeout: int = 15,
    retries: int = 2,
) -> str:
    req_headers = {
        "User-Agent": USER_AGENT,
        "Accept": "text/html,application/xhtml+xml,application/json,text/plain,*/*",
        "Accept-Language": "zh-CN,zh;q=0.9,en;q=0.8",
    }
    if headers:
        req_headers.update(headers)

    last_err: Exception | None = None
    for attempt in range(retries + 1):
        req = urllib.request.Request(url, data=data, headers=req_headers, method=method)
        try:
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                return resp.read().decode("utf-8", errors="replace")
        except Exception as exc:  # noqa: BLE001
            last_err = exc
            if attempt < retries:
                time.sleep(1.2 * (attempt + 1))
    raise RuntimeError(f"Request failed for {url}: {last_err}")


def http_json(
    url: str,
    *,
    method: str = "GET",
    payload: dict[str, Any] | None = None,
    form_data: dict[str, Any] | None = None,
    headers: dict[str, str] | None = None,
    timeout: int = 15,
    retries: int = 2,
) -> dict[str, Any]:
    req_headers: dict[str, str] = {"Accept": "application/json, text/plain, */*"}
    data_bytes: bytes | None = None
    if payload is not None:
        data_bytes = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        req_headers["Content-Type"] = "application/json; charset=utf-8"
    elif form_data is not None:
        data_bytes = urllib.parse.urlencode(form_data).encode("utf-8")
        req_headers["Content-Type"] = "application/x-www-form-urlencoded; charset=utf-8"
    if headers:
        req_headers.update(headers)
    raw = http_text(url, method=method, data=data_bytes, headers=req_headers, timeout=timeout, retries=retries)
    return json.loads(raw)


def fetch_tencent_careers(limit: int = 60) -> list[dict[str, Any]]:
    jobs: list[dict[str, Any]] = []
    page_size = 20
    pages = max(1, (limit + page_size - 1) // page_size)
    ts = int(time.time() * 1000)
    for page in range(1, pages + 1):
        url = (
            "https://careers.tencent.com/tencentcareer/api/post/Query"
            f"?timestamp={ts}&pageIndex={page}&pageSize={page_size}&language=zh-cn&area=cn"
        )
        data = http_json(url, headers={"Referer": "https://careers.tencent.com/search.html"})
        posts = (data.get("Data") or {}).get("Posts") or []
        if not posts:
            break
        for p in posts:
            post_id = str(p.get("PostId") or p.get("RecruitPostId") or "").strip()
            role = clean_text(p.get("RecruitPostName"), 120)
            if not post_id or not role:
                continue
            cities = split_cities([str(p.get("LocationName") or "")])
            post_url = str(p.get("PostURL") or "").strip()
            if post_url.startswith("http://"):
                post_url = "https://" + post_url[len("http://") :]
            if not post_url:
                post_url = f"https://careers.tencent.com/jobdesc.html?postId={post_id}"
            jobs.append(
                {
                    "id": f"tencent_careers:{post_id}",
                    "source": "tencent_careers",
                    "sourceName": "腾讯社招",
                    "company": "腾讯",
                    "role": role,
                    "city": cities[0],
                    "cities": cities,
                    "kind": "社招",
                    "category": clean_text(p.get("CategoryName"), 40),
                    "url": post_url,
                    "duties": clean_text(p.get("Responsibility")),
                    "requirements": clean_text(p.get("RequireWorkYearsName"), 120),
                    "updatedAt": normalize_date_str(p.get("LastUpdateTime")),
                }
            )
            if len(jobs) >= limit:
                return jobs
        time.sleep(0.4)
    return jobs


def fetch_tencent_join(limit: int = 60) -> list[dict[str, Any]]:
    jobs: list[dict[str, Any]] = []
    page_size = 20
    pages = max(1, (limit + page_size - 1) // page_size)
    today = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%d")
    for page in range(1, pages + 1):
        data = http_json(
            "https://join.qq.com/api/v1/position/searchPosition",
            method="POST",
            payload={
                "projectIdList": [],
                "keyword": "",
                "bgList": [],
                "workCountryType": 0,
                "workCityList": [],
                "recruitCityList": [],
                "positionList": [],
                "pageIndex": page,
                "pageSize": page_size,
            },
            headers={"Referer": "https://join.qq.com/post.html"},
        )
        posts = (data.get("data") or {}).get("positionList") or []
        if not posts:
            break
        for p in posts:
            pid = str(p.get("postId") or p.get("id") or "").strip()
            role = clean_text(p.get("positionTitle"), 120)
            if not pid or not role:
                continue
            cities = split_cities([str(p.get("workCities") or "")])
            label = str(p.get("recruitLabelName") or p.get("projectName") or "")
            kind = "实习" if "实习" in label or "实习" in role else "校招"
            bgs = clean_text(p.get("bgs"), 120)
            url = f"https://join.qq.com/post_detail.html?postid={pid}"
            jobs.append(
                {
                    "id": f"tencent_join:{pid}",
                    "source": "tencent_join",
                    "sourceName": "腾讯校招",
                    "company": "腾讯",
                    "role": role,
                    "city": cities[0],
                    "cities": cities,
                    "kind": kind,
                    "category": label or "校招",
                    "url": url,
                    "duties": f"事业群：{bgs}" if bgs else "",
                    "requirements": f"招聘项目：{label}" if label else "",
                    "updatedAt": today,
                }
            )
            if len(jobs) >= limit:
                return jobs
        time.sleep(0.4)
    return jobs


def fetch_bytedance(limit: int = 200, cutoff_date: str = "") -> list[dict[str, Any]]:
    jobs: list[dict[str, Any]] = []
    per_portal = max(20, limit // 2)
    portals = [
        (3, "https://jobs.bytedance.com/campus/position", "校招"),
        (2, "https://jobs.bytedance.com/experienced/position", "社招"),
    ]
    max_pages_per_portal = 12
    for portal_type, referer, default_kind in portals:
        offset = 0
        page_size = 20
        collected = 0
        pages_fetched = 0
        while collected < per_portal and pages_fetched < max_pages_per_portal:
            data = http_json(
                "https://jobs.bytedance.com/api/v1/search/job/posts",
                method="POST",
                payload={
                    "keyword": "",
                    "limit": page_size,
                    "offset": offset,
                    "job_category_id_list": [],
                    "location_code_list": [],
                    "subject_id_list": [],
                    "recruitment_id_list": [],
                    "portal_type": portal_type,
                    "portal_entrance": 1,
                },
                headers={"Referer": referer},
            )
            pages_fetched += 1
            posts = (data.get("data") or {}).get("job_post_list") or []
            if not posts:
                break
            for p in posts:
                pid = str(p.get("id") or "").strip()
                role = clean_text(p.get("title"), 120)
                if not pid or not role:
                    continue
                updated = normalize_date_str(p.get("publish_time") or p.get("update_time"))
                if cutoff_date and (not updated or updated < cutoff_date):
                    continue
                city_info = p.get("city_info") or {}
                city_list = p.get("city_list") or []
                raw_cities = [
                    str(c.get("name") or "") for c in city_list if isinstance(c, dict) and c.get("name")
                ]
                if not raw_cities and isinstance(city_info, dict) and city_info.get("name"):
                    raw_cities = [str(city_info["name"])]
                cities = split_cities(raw_cities)
                recruit = (p.get("recruit_type") or {}).get("name") or ""
                if "实习" in str(recruit) or "实习" in role:
                    kind = "实习"
                elif "校招" in str(recruit) or "应届" in str(recruit):
                    kind = "校招"
                else:
                    kind = default_kind
                category = clean_text((p.get("job_category") or {}).get("name"), 40)
                base_url = (
                    "https://jobs.bytedance.com/campus/position"
                    if portal_type == 3
                    else "https://jobs.bytedance.com/experienced/position"
                )
                jobs.append(
                    {
                        "id": f"bytedance:{pid}",
                        "source": "bytedance",
                        "sourceName": "字节跳动官网",
                        "company": "字节跳动",
                        "role": role,
                        "city": cities[0],
                        "cities": cities,
                        "kind": kind,
                        "category": category,
                        "url": f"{base_url}/{pid}/detail",
                        "duties": clean_text(p.get("description")),
                        "requirements": clean_text(p.get("requirement")),
                        "updatedAt": updated,
                    }
                )
                collected += 1
                if collected >= per_portal:
                    break
            offset += len(posts)
            time.sleep(0.35)
    return jobs


def fetch_netease(limit: int = 60) -> list[dict[str, Any]]:
    jobs: list[dict[str, Any]] = []
    page_size = 20
    pages = max(1, (limit + page_size - 1) // page_size)
    for page in range(1, pages + 1):
        data = http_json(
            "https://hr.163.com/api/hr163/position/queryPage",
            method="POST",
            payload={"currentPage": page, "pageSize": page_size},
            headers={"Referer": "https://hr.163.com/job-list.html"},
        )
        posts = (data.get("data") or {}).get("list") or []
        if not posts:
            break
        for p in posts:
            pid = str(p.get("id") or "").strip()
            role = clean_text(p.get("name"), 120)
            if not pid or not role:
                continue
            raw_places = p.get("workPlaceNameList") or []
            if isinstance(raw_places, str):
                raw_places = [raw_places]
            cities = split_cities([str(x) for x in raw_places])
            work_type = str(p.get("workType") or "")
            if "实习" in role or work_type == "1":
                kind = "实习"
            elif "校招" in role:
                kind = "校招"
            else:
                kind = "社招"
            jobs.append(
                {
                    "id": f"netease:{pid}",
                    "source": "netease",
                    "sourceName": "网易官网",
                    "company": "网易",
                    "role": role,
                    "city": cities[0],
                    "cities": cities,
                    "kind": kind,
                    "category": clean_text(p.get("firstPostTypeName"), 40),
                    "url": f"https://hr.163.com/job-detail.html?id={pid}",
                    "duties": clean_text(p.get("description")),
                    "requirements": clean_text(p.get("requirement")),
                    "updatedAt": normalize_date_str(p.get("updateTime")),
                }
            )
            if len(jobs) >= limit:
                return jobs
        time.sleep(0.4)
    return jobs


def fetch_meituan(limit: int = 60) -> list[dict[str, Any]]:
    jobs: list[dict[str, Any]] = []
    page_size = 20
    pages = max(1, (limit + page_size - 1) // page_size)
    for page in range(1, pages + 1):
        data = http_json(
            "https://zhaopin.meituan.com/api/official/job/getJobList",
            method="POST",
            payload={"page": {"pageNo": page, "pageSize": page_size}, "jobShareType": "1"},
            headers={"Referer": "https://zhaopin.meituan.com/"},
        )
        posts = (data.get("data") or {}).get("list") or []
        if not posts:
            break
        for p in posts:
            pid = str(p.get("jobUnionId") or "").strip()
            role = clean_text(p.get("name"), 120)
            if not pid or not role:
                continue
            city_list = p.get("cityList") or []
            raw_cities = [
                str(c.get("name") or "") for c in city_list if isinstance(c, dict) and c.get("name")
            ]
            cities = split_cities(raw_cities)
            job_type = str(p.get("jobType") or "")
            if "实习" in role or job_type == "2":
                kind = "实习"
            elif job_type == "1":
                kind = "校招"
            else:
                kind = "社招"
            jobs.append(
                {
                    "id": f"meituan:{pid}",
                    "source": "meituan",
                    "sourceName": "美团官网",
                    "company": "美团",
                    "role": role,
                    "city": cities[0],
                    "cities": cities,
                    "kind": kind,
                    "category": clean_text(p.get("jobFamily"), 40),
                    "url": f"https://zhaopin.meituan.com/web/position/detail?jobUnionId={pid}",
                    "duties": clean_text(p.get("jobDuty")),
                    "requirements": clean_text(p.get("jobRequirement")),
                    "updatedAt": normalize_date_str(p.get("refreshTime") or p.get("firstPostTime")),
                }
            )
            if len(jobs) >= limit:
                return jobs
        time.sleep(0.4)
    return jobs


def fetch_baidu(limit: int = 200) -> list[dict[str, Any]]:
    jobs: list[dict[str, Any]] = []
    seen: set[str] = set()
    page_size = 20
    recruit_types = [
        ("SOCIAL", "社招", "https://talent.baidu.com/jobs/social-list"),
        ("CAMPUS", "校招", "https://talent.baidu.com/jobs/list"),
        ("INTERN", "实习", "https://talent.baidu.com/jobs/list"),
    ]
    per_type = max(20, (limit + len(recruit_types) - 1) // len(recruit_types))
    pages = max(1, (per_type + page_size - 1) // page_size)
    for rtype, default_kind, referer in recruit_types:
        collected = 0
        for page in range(1, pages + 1):
            if len(jobs) >= limit or collected >= per_type:
                break
            try:
                data = http_json(
                    "https://talent.baidu.com/httservice/getPostListNew",
                    method="POST",
                    form_data={
                        "recruitType": rtype,
                        "pageSize": page_size,
                        "curPage": page,
                        "projectType": "",
                    },
                    headers={"Referer": referer},
                )
            except Exception:  # noqa: BLE001
                break
            posts = (data.get("data") or {}).get("list") or []
            if not posts:
                break
            for p in posts:
                pid = str(p.get("postId") or p.get("jobId") or "").strip()
                role = clean_text(p.get("name"), 120)
                if not pid or not role or pid in seen:
                    continue
                seen.add(pid)
                cities = split_cities([str(p.get("workPlace") or "")])
                kind = "实习" if ("实习" in role or rtype == "INTERN") else default_kind
                jobs.append(
                    {
                        "id": f"baidu:{pid}",
                        "source": "baidu",
                        "sourceName": "百度官网",
                        "company": "百度",
                        "role": role,
                        "city": cities[0],
                        "cities": cities,
                        "kind": kind,
                        "category": clean_text(p.get("postType"), 40),
                        "url": f"https://talent.baidu.com/jobs/detail/{rtype}/{pid}",
                        "duties": clean_text(p.get("workContent")),
                        "requirements": clean_text(p.get("serviceCondition")),
                        "updatedAt": normalize_date_str(p.get("updateDate") or p.get("publishDate")),
                    }
                )
                collected += 1
                if len(jobs) >= limit or collected >= per_type:
                    break
            time.sleep(0.35)
    return jobs


def fetch_liepin(limit: int = 60) -> list[dict[str, Any]]:
    jobs: list[dict[str, Any]] = []
    page_size = 40
    pages = max(1, (limit + page_size - 1) // page_size)
    headers = {
        "X-Client-Type": "web",
        "X-Fscp-Bi-Stat": "{}",
        "X-Fscp-Fe-Version": "",
        "X-Fscp-Std-Info": '{"client_id":"40108"}',
        "X-Fscp-Trace-Id": "1",
        "X-Fscp-Version": "1.1",
        "X-Requested-With": "XMLHttpRequest",
        "Referer": "https://www.liepin.com/",
    }
    for page in range(pages):
        data = http_json(
            "https://api-c.liepin.com/api/com.liepin.searchfront4c.pc-search-job",
            method="POST",
            payload={
                "data": {
                    "mainSearchPcConditionForm": {
                        "city": "410",
                        "dq": "410",
                        "currentPage": page,
                        "pageSize": min(page_size, limit - len(jobs)),
                        "key": "",
                    }
                }
            },
            headers=headers,
        )
        cards = ((data.get("data") or {}).get("data") or {}).get("jobCardList") or []
        if not cards:
            break
        for card in cards:
            job = card.get("job") or {}
            comp = card.get("comp") or {}
            pid = str(job.get("jobId") or "").strip()
            role = clean_text(job.get("title"), 120)
            company = clean_text(comp.get("compName"), 80)
            if not pid or not role or not company:
                continue
            dq = str(job.get("dq") or "").split("-")[0]
            cities = split_cities([dq])
            salary = clean_text(job.get("salary"), 40)
            edu = clean_text(job.get("requireEduLevel"), 40)
            exp = clean_text(job.get("requireWorkYears"), 40)
            labels = [str(x) for x in (job.get("labels") or []) if x]
            refresh = str(job.get("refreshTime") or "")
            updated = (
                f"{refresh[0:4]}-{refresh[4:6]}-{refresh[6:8]}"
                if len(refresh) >= 8 and refresh[:8].isdigit()
                else ""
            )
            kind = "实习" if "实习" in role else ("校招" if "校招" in role or "应届" in role else "社招")
            req_parts = [x for x in [edu, exp, f"薪资：{salary}" if salary else ""] if x]
            jobs.append(
                {
                    "id": f"liepin:{pid}",
                    "source": "liepin",
                    "sourceName": "猎聘",
                    "company": company,
                    "role": role,
                    "city": cities[0],
                    "cities": cities,
                    "kind": kind,
                    "category": clean_text(comp.get("compIndustry"), 40),
                    "salary": salary,
                    "url": str(job.get("link") or f"https://www.liepin.com/job/19{pid}.shtml"),
                    "duties": " · ".join(labels) if labels else "",
                    "requirements": " · ".join(req_parts),
                    "updatedAt": updated,
                }
            )
            if len(jobs) >= limit:
                return jobs
        time.sleep(0.5)
    return jobs


def fetch_zhaopin(limit: int = 200) -> list[dict[str, Any]]:
    jobs: list[dict[str, Any]] = []
    seen: set[str] = set()
    # Major cities on Zhaopin: BJ(530), SH(538), SZ(765), GZ(763), HZ(653), CD(801), NJ(635), WH(736)
    city_codes = ["530", "538", "765", "763", "653", "801", "635", "736"]
    per_city = max(15, (limit + len(city_codes) - 1) // len(city_codes))
    for code in city_codes:
        if len(jobs) >= limit:
            break
        city_count = 0
        for page in (1, 2):
            if city_count >= per_city or len(jobs) >= limit:
                break
            url = f"https://www.zhaopin.com/sou/jl{code}/p{page}"
            try:
                html = http_text(url, headers={"Referer": "https://www.zhaopin.com/"})
            except Exception:  # noqa: BLE001
                break
            m = re.search(r"__INITIAL_STATE__\s*=\s*(\{.*?\})\s*</script>", html, re.S)
            if not m:
                break
            state = json.loads(m.group(1))
            posts = state.get("positionList") or []
            if not posts:
                break
            for p in posts:
                pid = str(p.get("number") or "").strip()
                role = clean_text(p.get("name"), 120)
                company = clean_text(p.get("companyName"), 80)
                if not pid or not role or not company or pid in seen:
                    continue
                seen.add(pid)
                cities = split_cities([str(p.get("workCity") or "")])
                salary = clean_text(p.get("salary60"), 40)
                edu = clean_text(p.get("education"), 40)
                exp = clean_text(p.get("workingExp"), 40)
                skills = [
                    str(s.get("value") or "")
                    for s in (p.get("skillLabel") or [])
                    if isinstance(s, dict) and s.get("value")
                ]
                kind = "实习" if "实习" in role else ("校招" if "校招" in role or "应届" in role else "社招")
                req_parts = [x for x in [edu, exp, f"薪资：{salary}" if salary else ""] if x]
                jobs.append(
                    {
                        "id": f"zhaopin:{pid}",
                        "source": "zhaopin",
                        "sourceName": "智联招聘",
                        "company": company,
                        "role": role,
                        "city": cities[0],
                        "cities": cities,
                        "kind": kind,
                        "category": clean_text(p.get("property"), 40),
                        "salary": salary,
                        "url": str(p.get("positionURL") or f"https://www.zhaopin.com/jobdetail/{pid}.htm"),
                        "duties": clean_text(p.get("jobSummary") or ("标签：" + " / ".join(skills) if skills else "")),
                        "requirements": " · ".join(req_parts),
                        "updatedAt": normalize_date_str(p.get("publishTime")),
                    }
                )
                city_count += 1
                if city_count >= per_city or len(jobs) >= limit:
                    break
            time.sleep(0.4)
    return jobs


def fetch_nowcoder(limit: int = 60) -> list[dict[str, Any]]:
    jobs: list[dict[str, Any]] = []
    # recruitType: 1=校招, 2=实习
    per_type = max(10, limit // 2)
    for recruit_type, default_kind in [(1, "校招"), (2, "实习")]:
        page = 1
        collected = 0
        while collected < per_type:
            data = http_json(
                "https://www.nowcoder.com/np-api/u/job/square-search",
                method="POST",
                payload={"page": page, "pageSize": min(20, per_type - collected), "recruitType": recruit_type},
                headers={"Referer": "https://www.nowcoder.com/jobs/fulltime/center"},
            )
            rows = (data.get("data") or {}).get("datas") or []
            if not rows:
                break
            for row in rows:
                d = row.get("data") or {}
                pid = str(d.get("id") or "").strip()
                role = clean_text(d.get("jobName"), 120)
                comp_obj = d.get("recommendInternCompany") or {}
                company = clean_text(comp_obj.get("companyName") or comp_obj.get("companyShortName"), 80)
                if not pid or not role or not company:
                    continue
                raw_cities = d.get("jobCityList") or ([d.get("jobCity")] if d.get("jobCity") else [])
                cities = split_cities([str(c) for c in raw_cities if c])
                duties = ""
                requirements = ""
                ext_raw = d.get("ext")
                if isinstance(ext_raw, str) and ext_raw.startswith("{"):
                    try:
                        ext = json.loads(ext_raw)
                        duties = clean_text(ext.get("infos"))
                        requirements = clean_text(ext.get("requirements"))
                    except Exception:  # noqa: BLE001
                        pass
                smin = d.get("salaryMin")
                smax = d.get("salaryMax")
                salary = f"{smin}-{smax}k" if smin and smax else ""
                jobs.append(
                    {
                        "id": f"nowcoder:{pid}",
                        "source": "nowcoder",
                        "sourceName": "牛客",
                        "company": company,
                        "role": role,
                        "city": cities[0],
                        "cities": cities,
                        "kind": default_kind,
                        "category": clean_text(d.get("jobKeys"), 40),
                        "salary": salary,
                        "url": f"https://www.nowcoder.com/jobs/detail/{pid}",
                        "duties": duties,
                        "requirements": requirements,
                        "updatedAt": normalize_date_str(d.get("refreshTime") or d.get("updateTime")),
                    }
                )
                collected += 1
                if collected >= per_type:
                    break
            page += 1
            time.sleep(0.4)
    return jobs


def fetch_ncss(limit: int = 60) -> list[dict[str, Any]]:
    jobs: list[dict[str, Any]] = []
    page_size = 20
    pages = max(1, (limit + page_size - 1) // page_size)
    ts = int(time.time() * 1000)
    for page in range(1, pages + 1):
        url = (
            "https://www.ncss.cn/student/jobs/jobslist/ajax/"
            f"?jobType=&areaCode=&jobName=&monthPay=&industrySectors=&property="
            f"&categoryCode=&memberLevel=&recruitType=&offset={page}&limit={page_size}"
            f"&keyUnits=&degreeCode=&sourcesName=&sourcesType=&_={ts}"
        )
        data = http_json(
            url,
            headers={
                "Referer": "https://www.ncss.cn/student/jobs/index.html",
                "X-Requested-With": "XMLHttpRequest",
            },
        )
        posts = (data.get("data") or {}).get("list") or []
        if not posts:
            break
        for p in posts:
            pid = str(p.get("jobId") or "").strip()
            role = clean_text(p.get("jobName"), 120)
            company = clean_text(p.get("recName"), 80)
            if not pid or not role or not company:
                continue
            cities = split_cities([str(p.get("areaCodeName") or "")])
            low = p.get("lowMonthPay")
            high = p.get("highMonthPay")
            salary = f"{int(low)}-{int(high)}K" if low and high else ""
            degree = clean_text(p.get("degreeName"), 40)
            major = clean_text(p.get("major"), 60)
            prop = clean_text(p.get("recProperty"), 40)
            kind = "实习" if "实习" in role else "校招"
            req_parts = [x for x in [degree, major, f"薪资：{salary}" if salary else ""] if x]
            jobs.append(
                {
                    "id": f"ncss:{pid}",
                    "source": "ncss",
                    "sourceName": "国家大学生就业平台",
                    "company": company,
                    "role": role,
                    "city": cities[0],
                    "cities": cities,
                    "kind": kind,
                    "category": prop,
                    "salary": salary,
                    "url": f"https://www.ncss.cn/student/jobs/{pid}/detail.html",
                    "duties": f"单位性质：{prop}" if prop else "",
                    "requirements": " · ".join(req_parts),
                    "updatedAt": normalize_date_str(p.get("updateDate") or p.get("publishDate")),
                }
            )
            if len(jobs) >= limit:
                return jobs
        time.sleep(0.4)
    return jobs


SOURCES = [
    ("tencent_careers", "腾讯社招", "https://careers.tencent.com/", fetch_tencent_careers),
    ("tencent_join", "腾讯校招", "https://join.qq.com/", fetch_tencent_join),
    ("bytedance", "字节跳动", "https://jobs.bytedance.com/", fetch_bytedance),
    ("netease", "网易", "https://hr.163.com/", fetch_netease),
    ("meituan", "美团", "https://zhaopin.meituan.com/", fetch_meituan),
    ("baidu", "百度", "https://talent.baidu.com/", fetch_baidu),
    ("liepin", "猎聘", "https://www.liepin.com/", fetch_liepin),
    ("zhaopin", "智联招聘", "https://www.zhaopin.com/", fetch_zhaopin),
    ("nowcoder", "牛客", "https://www.nowcoder.com/jobs/fulltime/center", fetch_nowcoder),
    ("ncss", "国家大学生就业平台", "https://www.ncss.cn/student/jobs/index.html", fetch_ncss),
]


def write_json(path: Path, payload: Any) -> tuple[str, int]:
    path.parent.mkdir(parents=True, exist_ok=True)
    raw = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    path.write_bytes(raw)
    digest = hashlib.sha256(raw).hexdigest()
    return digest, len(raw)


def load_prev_shard(prev_dir: Path | None, source_id: str) -> list[dict[str, Any]]:
    if not prev_dir:
        return []
    shard = prev_dir / "sources" / f"{source_id}.json"
    if not shard.is_file():
        return []
    try:
        data = json.loads(shard.read_text(encoding="utf-8"))
        return data if isinstance(data, list) else []
    except Exception:  # noqa: BLE001
        return []


def filter_recent_jobs(items: list[dict[str, Any]], cutoff_date: str) -> list[dict[str, Any]]:
    """Keep only jobs published/updated on or after cutoff_date (YYYY-MM-DD)."""
    if not cutoff_date:
        return items
    kept: list[dict[str, Any]] = []
    for item in items:
        updated = str(item.get("updatedAt") or "").strip()
        if not updated:
            continue
        if updated >= cutoff_date:
            kept.append(item)
    return kept


def collect_all(out_dir: Path, prev_dir: Path | None, limit_per_source: int, days: int = 30) -> int:
    now_utc = dt.datetime.now(dt.timezone.utc)
    generated_at = utc_now_iso()
    version = now_utc.strftime("%Y.%m.%d.%H%M")
    cutoff_date = (now_utc - dt.timedelta(days=max(1, days))).strftime("%Y-%m-%d")
    all_jobs: list[dict[str, Any]] = []
    seen_ids: set[str] = set()
    source_meta: list[dict[str, Any]] = []
    ok_sources = 0

    for source_id, display_name, home_url, fetcher in SOURCES:
        status = "ok"
        error_msg = ""
        items: list[dict[str, Any]] = []
        try:
            if source_id == "bytedance":
                raw_items = fetcher(limit=limit_per_source, cutoff_date=cutoff_date)
            else:
                raw_items = fetcher(limit=limit_per_source)
            items = filter_recent_jobs(raw_items, cutoff_date)
            if not raw_items:
                raise RuntimeError("Empty job list returned")
            ok_sources += 1
            print(
                f"[OK] {source_id} ({display_name}): {len(items)}/{len(raw_items)} jobs within {days}d (>= {cutoff_date})"
            )
        except Exception as exc:  # noqa: BLE001
            status = "fallback"
            error_msg = str(exc)
            items = filter_recent_jobs(load_prev_shard(prev_dir, source_id), cutoff_date)
            if not items:
                status = "failed"
            print(f"[WARN] {source_id} ({display_name}) failed: {exc}; fallback={len(items)}", file=sys.stderr)

        for item in items:
            track_id, track_name = classify_job(
                str(item.get("role") or ""),
                str(item.get("category") or ""),
                str(item.get("duties") or ""),
            )
            item["track"] = track_id
            item["trackName"] = track_name

        shard_rel = f"sources/{source_id}.json"
        shard_sha, shard_bytes = write_json(out_dir / shard_rel, items)
        source_meta.append(
            {
                "id": source_id,
                "name": display_name,
                "homeUrl": home_url,
                "file": shard_rel,
                "count": len(items),
                "bytes": shard_bytes,
                "sha256": shard_sha,
                "status": status,
                "updatedAt": generated_at,
                **({"error": error_msg} if error_msg else {}),
            }
        )
        for item in items:
            jid = str(item.get("id") or "")
            if jid and jid not in seen_ids:
                seen_ids.add(jid)
                all_jobs.append(item)

    all_jobs.sort(key=lambda j: (j.get("updatedAt") or "", j.get("id") or ""), reverse=True)

    # Write lightweight category index shards for on-demand client fetching
    by_track: dict[str, list[dict[str, Any]]] = {tid: [] for tid, _ in JOB_TRACKS}
    for job in all_jobs:
        tid = str(job.get("track") or "admin")
        if tid not in by_track:
            tid = "admin"
        by_track[tid].append(to_index_item(job))

    category_meta: list[dict[str, Any]] = []
    for tid, tname in JOB_TRACKS:
        cat_items = by_track[tid]
        cat_rel = f"categories/{tid}.json"
        cat_sha, cat_bytes = write_json(out_dir / cat_rel, cat_items)
        category_meta.append(
            {
                "id": tid,
                "name": tname,
                "file": cat_rel,
                "count": len(cat_items),
                "bytes": cat_bytes,
                "sha256": cat_sha,
            }
        )

    jobs_sha, jobs_bytes = write_json(out_dir / "jobs.json", all_jobs)

    # Preserve existing announcements if present, otherwise initialize an empty list.
    news_items: list[dict[str, Any]] = []
    if prev_dir and (prev_dir / "news.json").is_file():
        try:
            loaded = json.loads((prev_dir / "news.json").read_text(encoding="utf-8"))
            if isinstance(loaded, list):
                news_items = loaded
        except Exception:  # noqa: BLE001
            news_items = []
    news_sha, news_bytes = write_json(out_dir / "news.json", news_items)

    manifest = {
        "schemaVersion": SCHEMA_VERSION,
        "version": version,
        "generatedAt": generated_at,
        "maxAgeDays": days,
        "cutoffDate": cutoff_date,
        "totalJobs": len(all_jobs),
        "jobsFile": "jobs.json",
        "jobsBytes": jobs_bytes,
        "jobsSha256": jobs_sha,
        "newsFile": "news.json",
        "newsBytes": news_bytes,
        "newsSha256": news_sha,
        "categories": category_meta,
        "sources": source_meta,
    }
    write_json(out_dir / "manifest.json", manifest)
    track_summary = ", ".join(f"{c['name']}:{c['count']}" for c in category_meta if c["count"] > 0)
    print(f"[DONE] Total {len(all_jobs)} jobs (>= {cutoff_date}) from {ok_sources}/{len(SOURCES)} live sources -> {out_dir}")
    print(f"[TRACKS] {track_summary}")
    return 0 if all_jobs else 1


def main() -> int:
    parser = argparse.ArgumentParser(description="Collect public job listings for OfferBird.")
    parser.add_argument("--out-dir", type=Path, default=Path("dist/data"), help="Output directory")
    parser.add_argument("--prev-dir", type=Path, default=None, help="Previous snapshot directory for fallback")
    parser.add_argument("--limit", type=int, default=200, help="Max jobs per source")
    parser.add_argument("--days", type=int, default=30, help="Only keep jobs published/updated within recent N days")
    args = parser.parse_args()
    return collect_all(args.out_dir, args.prev_dir, args.limit, args.days)


if __name__ == "__main__":
    raise SystemExit(main())
