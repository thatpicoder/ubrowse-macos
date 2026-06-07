//
//  FlappyBird.swift
//  UBrowse
//
//  Created by dylan on 6/6/26.
//

let flappyBirdHTML = """
<!DOCTYPE html>
<html>
<head>
<style>
    body { margin: 0; overflow: hidden; background: #70c5ce; font-family: Arial, sans-serif; user-select: none; }
    canvas { display: block; }
    #ui { position: absolute; top: 20px; left: 20px; color: white; font-size: 32px; font-weight: bold; text-shadow: 3px 3px 0 #000; z-index: 10; }
</style>
</head>
<body>
<div id="ui">Score: <span id="score">0</span></div>
<canvas id="gameCanvas"></canvas>
<script>
    const canvas = document.getElementById("gameCanvas");
    const ctx = canvas.getContext("2d");
    function resize() { canvas.width = window.innerWidth; canvas.height = window.innerHeight; }
    window.addEventListener("resize", resize);
    resize();
    let frames = 0, score = 0;
    let gameOver = false;
    const bird = { x: window.innerWidth * 0.2, y: 150, width: 34, height: 24, gravity: 0.35, jump: 6.5, velocity: 0 };
    let pipes = [];
    const pipeWidth = 60;
    const gap = 160;
    window.addEventListener("keydown", (e) => { if (e.code === "Space") flap(); });
    window.addEventListener("mousedown", flap);
    function flap() {
        if (gameOver) {
            bird.y = 150; bird.velocity = 0;
            pipes = []; score = 0; frames = 0;
            document.getElementById("score").innerText = score;
            gameOver = false; loop();
        } else {
            bird.velocity = -bird.jump;
        }
    }
    function draw() {
        ctx.fillStyle = "#70c5ce"; ctx.fillRect(0, 0, canvas.width, canvas.height);
        ctx.fillStyle = "#f2b736";
        ctx.fillRect(bird.x, bird.y, bird.width, bird.height);
        ctx.fillStyle = "#73bf2e";
        for (let i = 0; i < pipes.length; i++) {
            let p = pipes[i];
            ctx.fillRect(p.x, 0, pipeWidth, p.top);
            ctx.fillRect(p.x, canvas.height - p.bottom, pipeWidth, p.bottom);
        }
        ctx.fillStyle = "#ded895";
        ctx.fillRect(0, canvas.height - 30, canvas.width, 30);
    }
    function update() {
        bird.velocity += bird.gravity;
        bird.y += bird.velocity;
        if (bird.y + bird.height >= canvas.height - 30 || bird.y <= 0) gameOver = true;
        if (frames % 120 === 0) {
            let topHeight = Math.max(40, Math.random() * (canvas.height - gap - 80));
            let bottomHeight = canvas.height - gap - topHeight;
            pipes.push({ x: canvas.width, top: topHeight, bottom: bottomHeight, passed: false });
        }
        for (let i = 0; i < pipes.length; i++) {
            let p = pipes[i];
            p.x -= 3.5;
            if (bird.x < p.x + pipeWidth && bird.x + bird.width > p.x &&
                (bird.y < p.top || bird.y + bird.height > canvas.height - p.bottom)) {
                gameOver = true;
            }
            if (p.x + pipeWidth < bird.x && !p.passed) {
                score++; p.passed = true;
                document.getElementById("score").innerText = score;
            }
        }
        pipes = pipes.filter(p => p.x + pipeWidth > 0);
        frames++;
    }
    function loop() {
        if (!gameOver) { update(); draw(); requestAnimationFrame(loop); }
        else {
            ctx.fillStyle = "black"; ctx.font = "bold 40px Arial";
            ctx.fillText("Game Over - Press Space to Restart", canvas.width / 2 - 320, canvas.height / 2);
        }
    }
    loop();
</script>
</body>
</html>
"""
