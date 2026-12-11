# BAO AI STUDIO — RunPod 블렌더 5.3 GPU 병렬 렌더 표준 워크플로 (내부 봇 · 외부 작업자 공통)

> **적용 범위**: BAO AI STUDIO 내부 전 봇(`BAO 총괄`, `중국숏폼 담당`, `네가 죽기 3초 전` 등), 서브에이전트, 외부 작업자(Codex/Fable/Neon 등)의 모든 Blender 프리비즈 및 중량 GPU 렌더 작업.

---

## 1. 절대 운영 원칙
1. **호출 승인제 (무단 생성 금지)**: 로컬에서 `.blend` 설계·ASSERT·스틸 QC를 100% 통과한 뒤, **감독님 명시 승인(호출)** 시에만 RunPod Pod를 생성한다.
2. **사전 등록 템플릿 사용 (필수)**:
   - **Template Name**: `bao-blender-53-previs`
   - **Template ID**: **`3f1oasd2km`**
   - **Image**: `nvidia/cuda:12.4.1-runtime-ubuntu22.04` (1.4 GB 초경량 · 부팅 즉시 SSH + Blender 5.3.0 + FFmpeg + Xvfb 자동 준비)
   - **Disk / Port**: `20 GB` / `22/tcp` (`startSsh=true`, `startJupyter=false`, 월 유지비 `$0.00`)
3. **완료 즉시 영구 종료(Terminate) + 404 2차 검증 의무**:
   - MP4 회수 및 `ffprobe` 검증 완료(또는 실패 중단) **즉시** `delete-pod` 호출.
   - 반드시 `get-pod(<podId>)` 재조회로 **`404 Not Found`**를 확인해 보고한다. Pod를 켜 둔 채 턴을 종료하지 않는다.

---

## 2. 용도별 권장 GPU 선택 기준
| 작업 유형 | 1순위 GPU | 대안 GPU | 비고 |
|---|---|---|---|
| **1화 단독 즉시 렌더** | **`RTX 3090`** (24GB · 32 vCPU · `$0.22~0.50/hr`) | `RTX A5000` (`$0.27/hr`) | 32 vCPU로 블렌더 5시퀀스 + ffmpeg 동시 인코딩 병목 0 (2,800f 기준 약 50초 · `$0.015~0.023`) |
| **다중 화(10~50화) 동시 쪼개기 양산** | **`RTX A5000`** (`$0.27/hr` · 24GB · `10 max`) | **`RTX 4000 Ada`** (`$0.28/hr` · 20GB · `8 max`) | 여러 대 동시 병렬 가성비 최강 |
| **무거운 Cycles / 고밀도 VFX 배경** | **`L40 / L40S`** (48GB) | `RTX 4090` (24GB) | 프리비즈(Workbench)에는 과스펙·비효율이므로 사용 금지 |

---

## 3. 표준 실행 절차 (4단계)
1. **로컬 사전 검증 (0원)**:
   - 정본 배경 1:1 앵커(낮/시간대 일치) + 팔·손·발 연기 0% 정적 마네킹(시선/몸 행동처리만) + 장면 경계 시퀀스(모두 `≤30s`, 매 장면 첫 컷 `WS` 1컷) + 대화 컷 숏폼 밀착(`MS 22~23% · MCU 25~27% · CU 28~31%`, `54~68mm`, 점핑 0 · 180° 축 고정 · 오빗 0°).
   - `.blend` 베이크 후 로컬 저해상도 전 컷 스틸 QC 시트(`~3초`, 0원) 육안 통과.
2. **Pod 단기 생성 (호출 승인 시)**:
   - RunPod MCP `create-pod`: `templateId="3f1oasd2km"`, 권장 GPU 1대(또는 승인된 N대) 생성 → `get-pod`로 `RUNNING` 및 `ssh` host/port 확보.
3. **범용 1줄 병렬 렌더 실행 (`D:\KODEX\Tools\bin\runpod_blender_render.py`)**:
   ```bash
   # 예 1: 장면 경계 5시퀀스 직접 지정
   python D:\KODEX\Tools\bin\runpod_blender_render.py <SSH_HOST> <SSH_PORT> ^
     --blend "D:\...\master.blend" ^
     --out-dir "D:\...\renders" ^
     --full-name "EP03_FULL_previz.mp4" ^
     --seq ep03_seq01:0:635 --seq ep03_seq02:636:1017 --seq ep03_seq03:1018:1475 --seq ep03_seq04:1476:2195 --seq ep03_seq05:2196:2818

   # 예 2: 임의 .blend 자동 5분할 병렬 렌더
   python D:\KODEX\Tools\bin\runpod_blender_render.py <SSH_HOST> <SSH_PORT> ^
     --blend "D:\...\master.blend" ^
     --out-dir "D:\...\renders" ^
     --full-frames 0:2818 --chunks 5 --full-name "FULL_previz.mp4"
   ```
   - `RUNPOD_BLENDER_RENDER_OK` 출력 및 로컬 `ffprobe` 전수 프레임 검증 확인.
4. **즉시 종료 및 2차 검증**:
   - `delete-pod(<podId>)` → HTTP `204`
   - `get-pod(<podId>)` → **`404 Not Found`** 확인 + 전후 잔액(`get-balance`) 보고.

---

## 4. 외부 작업자(Pod 권한 없는 봇/워커) 인계 규칙
- RunPod MCP 권한이 없는 봇/외부 작업자는 **절대 키 파일을 열거나 로컬 PC에서 무거운 장편 렌더를 돌리지 않는다.**
- 로컬에서 `.blend` 파일 + 전 컷 스틸 QC 시트(0원) + 시퀀스 프레임 범위(`--seq name:f0:f1`)까지만 100% 완성해 두고, **`BAO 총괄`에게 RunPod 렌더 호출(`templateId=3f1oasd2km` + `runpod_blender_render.py`)을 요청**한다.
