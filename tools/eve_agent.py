# tools/eve_agent.py — NEUROEVOLUTION (NEAT-style) agent for the EVE scroll stage.
#
# This is the "neural net self-play" system: a population of small feed-forward
# networks evolves to maximize how far Eve gets, learning pit-jumps / enemy-whips
# from reward instead of hand-written rules.  Pure Python (no torch/numpy needed)
# because plat_sim is already a fast deterministic sim — the whole point of the
# EVE setup vs. the pixel-based Mario projects.
#
# Baseline to beat: tools/eve_autopilot.py (classical heuristic, scores best_px
# 246 / clears the stage).  The winner is saved to JSON and verified on FCEUX.
import sys, os, random, math, json
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from eve_env import EveScrollEnv, N_ACTIONS, OBS_DIM

N_HID = 10
BEST_PATH = os.path.join(ROOT, "rom", "build", "eve_agent_best.json")


def make_net(rng):
    return {
        "w1": [[rng.gauss(0, 1) for _ in range(OBS_DIM)] for _ in range(N_HID)],
        "b1": [rng.gauss(0, 0.3) for _ in range(N_HID)],
        "w2": [[rng.gauss(0, 1) for _ in range(N_HID)] for _ in range(N_ACTIONS)],
        "b2": [rng.gauss(0, 0.3) for _ in range(N_ACTIONS)],
    }


def forward(net, obs):
    hid = [math.tanh(sum(w * x for w, x in zip(row, obs)) + b)
           for row, b in zip(net["w1"], net["b1"])]
    return [math.tanh(sum(w * x for w, x in zip(row, hid)) + b)
            for row, b in zip(net["w2"], net["b2"])]


def pick(net, obs, rng, explore=0.1):
    out = forward(net, obs)
    if rng.random() < explore:
        return rng.randrange(N_ACTIONS)
    return max(range(N_ACTIONS), key=lambda i: out[i])


def evaluate(net, env, episodes, rng, start_px, max_steps=160):
    # DEPLOY policy (argmax, explore=0) so fitness is honest — the old ~10% action
    # noise let a jump-heavy net "clear" only by accident, inflating GA fitness
    # (eval-with-noise vs. deploy-argmax mismatch).  Score over a FIXED set of
    # starts (the full-stage entry 40 + the curriculum start) so every net is
    # judged on the same scenarios AND the net generalizes instead of overfitting
    # one trajectory.  Fitness = reward-to-go (progress + clear bonus - penalties).
    fits = []
    for sp in (40, start_px)[:max(1, episodes)]:
        obs = env.reset(sp)
        done = False
        steps = 0
        while not done and steps < max_steps:
            obs, r, done, info = env.step(pick(net, obs, rng, explore=0.0))
            steps += 1
        fits.append(env.ep_reward)
    return sum(fits) / len(fits)


def _cxl(a, b, rng):
    return [x if rng.random() < 0.5 else y for x, y in zip(a, b)]


def _cxm(a, b, rng):
    return [_cxl(ra, rb, rng) for ra, rb in zip(a, b)]


def crossover(a, b, rng):
    return {"w1": _cxm(a["w1"], b["w1"], rng), "b1": _cxl(a["b1"], b["b1"], rng),
            "w2": _cxm(a["w2"], b["w2"], rng), "b2": _cxl(a["b2"], b["b2"], rng)}


def mutate(net, rng, rate=0.15, scale=0.4):
    for k in ("w1", "w2"):                    # weight matrices (rows of weights)
        for row in net[k]:
            for i in range(len(row)):
                if rng.random() < rate:
                    row[i] += rng.gauss(0, scale)
    for k in ("b1", "b2"):                    # bias vectors (flat floats)
        for i in range(len(net[k])):
            if rng.random() < rate:
                net[k][i] += rng.gauss(0, scale)


def train(gens=15, pop=12, episodes=1, start_px=80, seed=1, verbose=True):
    rng = random.Random(seed)
    env = EveScrollEnv()
    population = [make_net(rng) for _ in range(pop)]
    best = (-1.0, None)
    for g in range(gens):
        scored = sorted(((evaluate(n, env, episodes, rng, start_px), n)
                         for n in population), key=lambda x: -x[0])
        fits = [f for f, _ in scored]
        if verbose:
            print(f"gen {g:2d}: best={fits[0]:6.1f} avg={sum(fits)/len(fits):6.1f} "
                  f"worst={fits[-1]:6.1f}", flush=True)
        if fits[0] > best[0]:
            best = (fits[0], scored[0][1])
        nxt = [scored[0][1], scored[1][1]]                 # elitism
        half = max(2, pop // 2)
        while len(nxt) < pop:
            a = rng.choice(scored[:half])[1]
            b = rng.choice(scored[:half])[1]
            c = crossover(a, b, rng)
            mutate(c, rng)
            nxt.append(c)
        population = nxt
    return best


def replay(net, start_px=40, max_steps=300):
    """Run a trained net and report how far it gets (for the demo / verify)."""
    rng = random.Random(123)
    env = EveScrollEnv()
    obs = env.reset(start_px)
    done = False
    steps = 0
    while not done and steps < max_steps:
        obs, r, done, info = env.step(pick(net, obs, rng, explore=0.0))
        steps += 1
    return env.best_px, env.cleared, info


if __name__ == "__main__":
    gens = int(sys.argv[1]) if len(sys.argv) > 1 else 15
    print(f"=== neuroevolution: learn the scroll stage (start_px=80, {gens} gens) ===")
    fit, net = train(gens=gens, pop=12, episodes=2, start_px=80)
    print(f"best fitness (avg reward-to-go over 2 episodes) = {fit:.1f}")
    with open(BEST_PATH, "w") as f:
        json.dump(net, f)
    print("saved best net ->", BEST_PATH)
    bp, clr, info = replay(net, start_px=40)
    print(f"replay from start_px=40: best_px={bp} cleared_stage={clr} hp={info['hp']}")