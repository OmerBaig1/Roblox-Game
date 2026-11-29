"""
Paints one cover illustration per game from briefs.py with a local SDXL model (DreamShaper XL Lightning).

    python paint.py OUT_DIR [name ...]        # no names = every game missing from OUT_DIR

Same game -> same seed, so a cover can be repainted identically. Output: OUT_DIR/<slug>.png at 512x624.
"""
import os
import re
import sys
import zlib

import torch
from PIL import Image
from diffusers import DPMSolverMultistepScheduler, StableDiffusionXLPipeline

from briefs import B, LOOK, NEGATIVE, STYLE

MODEL = "Lykon/dreamshaper-xl-lightning"
W, H = 896, 1088
OUT_W, OUT_H = 512, 624


def slug(name):
    return re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")


# pull the model's glossy, oversaturated finish toward a printed cover: less saturation, a touch of grain
SAT = {"mobile": 0.95, "roblox": 0.95, "toon3d": 0.88, "arcade": 0.9, "nes": 0.85, "pixel": 0.92, "anime": 0.88}


def grade(img, look):
    import numpy as np
    from PIL import ImageEnhance
    img = ImageEnhance.Color(img).enhance(SAT.get(look, 0.78))
    if look in ("real", "dark", "hand", "rubberhose", "nes", "arcade"):
        a = np.asarray(img).astype(np.float32)
        a += np.random.default_rng(0).normal(0, 4.0, a.shape[:2])[..., None]
        img = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    return img


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    names = sys.argv[2:] or [n for n in B if not os.path.exists(os.path.join(out, slug(n) + ".png"))]
    if not names:
        return
    pipe = StableDiffusionXLPipeline.from_pretrained(MODEL, torch_dtype=torch.float16, variant="fp16")
    pipe.scheduler = DPMSolverMultistepScheduler.from_config(pipe.scheduler.config, algorithm_type="sde-dpmsolver++", use_karras_sigmas=True)
    pipe.enable_model_cpu_offload()  # 8 GB card
    pipe.vae.enable_tiling()
    for i, arg in enumerate(names):
        name, _, variant = arg.partition("@")  # "Name@2" paints another take with a different seed
        look, brief = B[name]
        prompt = f"{brief}, {LOOK[look]}, {STYLE}"
        g = torch.Generator("cpu").manual_seed(zlib.crc32(name.encode()) + int(variant or 0) * 7919)
        img = pipe(prompt, negative_prompt=NEGATIVE, width=W, height=H, num_inference_steps=6, guidance_scale=2.0, generator=g).images[0]
        grade(img.resize((OUT_W, OUT_H), resample=3), look).save(os.path.join(out, slug(name) + (variant and "@" + variant or "") + ".png"))
        print(f"{i + 1}/{len(names)} {name}", flush=True)


if __name__ == "__main__":
    main()
