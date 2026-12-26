# Qwen-Image-Edit-2511 エロ焼き込み版（Phr00t Rapid AIO NSFW v19）用
# RunPod Serverless 機械のレシピ。Wan / MiniMax H3 の機械とは別物。
#
# 本体は1ファイルに全部入り:
# - Qwen-Image-Edit-2511 系の本体（FP8）
# - 指示と画像を読む部品（CLIP / Qwen2.5-VL 系）
# - VAE
# - 速くする部品（Lightning）とエロ用部品（NSFW LoRA 群）の焼き込み
# そのため、別途 text encoder / VAE / LoRA ファイルは要らない。
# 作者は v19 を「編集の一貫性（顔などが変わりにくい）」が一番良い版とし、
# v23 を「指示通り」が強い版としている。今回は顔優先で v19。
#
# 入手先（公開リポジトリ、gated ではない）:
#   https://huggingface.co/Phr00t/Qwen-Image-Edit-Rapid-AIO/blob/main/v19/Qwen-Rapid-AIO-NSFW-v19.safetensors
# 大きさは約28.4GB。組み立て時に SHA-256 を照合し、違えば失敗させる。

FROM runpod/worker-comfyui:5.10.0-base

# 5.10.0-base は H3 機械で実績のある土台（ComfyUI 0.34.0 同梱）。
# Qwen 編集用ノード（TextEncodeQwenImageEditPlus）が要るため、
# H3 機械と同じ ComfyUI v0.43.1 へ更新し、必要なノードがあるか確認する。
# 更新や確認に失敗したら組み立て自体を失敗させる（壊れた機械を作らない）。
ARG COMFYUI_VERSION=v0.43.1
RUN cd /comfyui && \
    git fetch --tags --depth 1 origin "refs/tags/${COMFYUI_VERSION}:refs/tags/${COMFYUI_VERSION}" && \
    git checkout "${COMFYUI_VERSION}" && \
    pip install --no-cache-dir -r requirements.txt && \
    test -f comfy_extras/nodes_qwen.py && \
    grep -q "class TextEncodeQwenImageEditPlus" comfy_extras/nodes_qwen.py && \
    grep -rq "class CheckpointLoaderSimple" . && \
    grep -rq "class FluxKontextMultiReferenceLatentMethod" comfy_extras/ && \
    grep -rq "class ModelSamplingAuraFlow" comfy_extras/ && \
    rm -rf .git && \
    find /comfyui -type d -name __pycache__ -prune -exec rm -rf {} + && \
    rm -rf /root/.cache /var/lib/apt/lists/* /tmp/* && \
    echo "ComfyUI ${COMFYUI_VERSION} / Qwen edit nodes OK"

# 本体（約28.4GB）を checkpoints へ焼き込む。
# 匿名ダウンロード前提（公開・gated ではない）。トークンは使わない。
# 落とした後に SHA-256 を照合する。途中で切れたり別物だったりしたら失敗する。
RUN mkdir -p /comfyui/models/checkpoints && \
    cd /comfyui/models/checkpoints && \
    wget -q -O Qwen-Rapid-AIO-NSFW-v19.safetensors \
        https://huggingface.co/Phr00t/Qwen-Image-Edit-Rapid-AIO/resolve/main/v19/Qwen-Rapid-AIO-NSFW-v19.safetensors && \
    size=$(stat -c%s Qwen-Rapid-AIO-NSFW-v19.safetensors) && \
    echo "checkpoint bytes: $size" && \
    test "$size" -gt 27000000000 && \
    test "$size" -lt 30000000000 && \
    echo "ba71575515709c9912560d1176b2386eaa49294fedc6ce57b9734aa57e91e5ac  Qwen-Rapid-AIO-NSFW-v19.safetensors" | sha256sum -c - && \
    ls -lh Qwen-Rapid-AIO-NSFW-v19.safetensors
