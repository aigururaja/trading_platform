# MATLAB Trading Platform — Claude Code Master Context
# =====================================================
# CRITICAL: Read this entire file before taking any action.

## Project Identity
- Name: MATLAB Trading Platform
- Language: MATLAB (base only, no toolboxes) + Python bridge (computation only)
- Platform: Windows laptop
- MATLAB path: C:\Program Files\MATLAB\R2025b\bin\matlab.exe
- Python path: C:\Users\mehaa\AppData\Local\Programs\Python\Python312\python.exe
- Project root: C:\dev\trading_platform

## Specification Documents
- Full spec: docs/spec_v05.md (or reference the original spec documents)
- Development guide: docs/doc5_direct_connection_development_guide.docx
- This CLAUDE.md is the live truth — spec docs are reference only

## Architecture (never deviate from this)
- UI: MATLAB only (uifigure, uiaxes, uibutton — base MATLAB, no toolboxes)
- Computation: Python (called silently via pyrunfile/py.*)
- NO Python GUI ever (no tkinter, PyQt, Streamlit)
- 3 user roles: trainer (paper only), trainee (paper only), live_trader (paper or live)

## Sprint System
- See STATUS.md for current sprint and progress
- Each sprint has one named test file: tests/test_S[NN]_[name].m
- A sprint is DONE only when its named test file passes 100%
- Never start the next sprint until current sprint test fully passes

## Python Bridge Rules
- Default execution: OutOfProcess (pyenv ExecutionMode='OutOfProcess')
- All Python calls wrapped in try/catch with fallback
- Serialization: MATLAB double array -> Python via pyrunfile variable passing

## Code Standards
- All MATLAB functions: header comment with description, inputs, outputs, example
- All Python functions: docstring with Args, Returns, Example
- No hardcoded paths — use cfg.matlabRoot, cfg.pythonPath from config/config.m
- All API keys: config/credentials.m only (gitignored)

## Test Standards
- Every test file is named: tests/test_S[NN]_[descriptive_name].m
- Every test must print PASS or FAIL for each sub-test
- Run tests with: matlab -batch "run_sprint_test('S01')" (or equivalent)
- Test output must be pasteable back to Claude to diagnose failures

## Current State
- See STATUS.md for current sprint, completed sprints, and next action

## MATLAB Command to Run Tests
matlab -nodisplay -nosplash -batch "addpath(genpath('.')); run_test('S01')"
# (replace S01 with current sprint number)

## Never Do These
- Never use MATLAB toolboxes
- Never create a Python GUI
- Never put credentials in any file except config/credentials.m
- Never skip writing the sprint test file
- Never mark a sprint done unless its test file passes
