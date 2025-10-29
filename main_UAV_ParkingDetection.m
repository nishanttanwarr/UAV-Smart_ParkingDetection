%% UAV-Based Smart Parking Slot Detection System
% Main Control Script
% Author: Himanshu Kumar
% Date: October 2025

clc; clear; close all;

%% System Initialization
fprintf('=== UAV Smart Parking Detection System ===\n');
fprintf('Initializing system...\n');
fprintf('Date: %s\n', datestr(now));
fprintf('\n');

% Add paths (if using separate folders)
addpath('utils');
addpath('data');

%% 1. Configuration and Parameters
config = UAV_Config();
fprintf('Configuration loaded successfully.\n');

%% 2. Initialize Parking Area
parkingArea = initializeParkingArea(config);
fprintf('Parking area initialized: %dx%d grid\n', ...
    config.parkingRows, config.parkingCols);

%% 3. Create UAV Model
uav = createUAVModel(config);
fprintf('UAV model created.\n');

%% 4. Generate Optimal Flight Path
fprintf('\nGenerating initial flight path...\n');
flightPath = generateFlightPath(parkingArea, config);
fprintf('Initial flight path generated: %d waypoints\n', size(flightPath, 1));
if strcmp(config.pathType, 'adaptive')
    fprintf('Note: Path will be dynamically adjusted during flight\n');
end

%% 5. Initialize Visualization
fig = initializeVisualization(parkingArea, flightPath, config);
fprintf('Visualization initialized.\n\n');

%% 6. Start UAV Mission
fprintf('=== Starting UAV Mission ===\n');
fprintf('Phase 1: Takeoff\n');

% Takeoff sequence
uavState = executeTakeoff(uav, config, fig);
pause(1);

fprintf('\nPhase 2: Area Scanning\n');

% Scanning and detection
detectionResults = executeScanMission(uav, uavState, flightPath, ...
    parkingArea, config, fig);

fprintf('\nPhase 3: Landing\n');

% Landing sequence
executeLanding(uav, uavState, config, fig);

%% 7. Data Analysis and Results
fprintf('\n=== Mission Complete ===\n');
analyzeResults(detectionResults, parkingArea, config);

%% 8. Generate Report
generateReport(detectionResults, parkingArea, config);

fprintf('\nAll results saved to output folder.\n');
fprintf('Thank you for using UAV Smart Parking Detection System!\n');