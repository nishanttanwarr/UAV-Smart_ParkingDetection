function config = UAV_Config()
%% UAV_Config - Configuration parameters for the UAV parking detection system
% Returns a structure containing all system parameters

    config = struct();
    
    %% Parking Area Parameters
    config.parkingRows = 8;           % Number of parking rows
    config.parkingCols = 10;          % Number of parking columns
    config.slotWidth = 2.5;           % Width of parking slot (meters)
    config.slotLength = 5.0;          % Length of parking slot (meters)
    config.laneWidth = 6.0;           % Width of driving lane (meters)
    
    %% UAV Flight Parameters
    config.cruiseAltitude = 15;       % Operating altitude (meters)
    config.takeoffAltitude = 15;      % Target altitude after takeoff
    config.cruiseSpeed = 3;           % Horizontal speed (m/s)
    config.verticalSpeed = 1.5;       % Vertical speed for takeoff/landing (m/s)
    config.hoverTime = 2;             % Hover time at each waypoint (seconds)
    
    %% UAV Physical Parameters
    config.uavMass = 1.5;             % UAV mass (kg)
    config.rotorCount = 4;            % Number of rotors
    config.maxTilt = 15;              % Maximum tilt angle (degrees)
    
    %% Camera Parameters
    config.cameraFOV = 60;            % Field of view (degrees)
    config.cameraResolution = [1920, 1080]; % Resolution [width, height]
    config.minDetectionAlt = 8;       % Minimum altitude for detection (m)
    config.maxDetectionAlt = 25;      % Maximum altitude for detection (m)
    
    %% Detection Parameters
    config.occupancyProbability = 0.65; % Probability that a slot is occupied
    config.detectionAccuracy = 0.95;   % Detection accuracy
    config.minConfidence = 0.80;       % Minimum confidence threshold
    
    %% Simulation Parameters
    config.timeStep = 0.1;            % Simulation time step (seconds)
    config.animationSpeed = 1;        % Animation speed multiplier
    config.showTrajectory = true;     % Show UAV trajectory
    config.realTimeDisplay = true;    % Update display in real-time
    
    %% Path Planning Parameters
    config.pathType = 'adaptive';     % 'serpentine', 'spiral', or 'adaptive'
    config.coverageOverlap = 0.2;     % Overlap between scan lines (20%)
    config.waypointSpacing = 5;       % Spacing between waypoints (meters)
    config.dynamicReplanning = true;  % Enable dynamic path replanning
    config.prioritizeUnscanned = true; % Prioritize unscanned areas
    
    %% Output Parameters
    config.saveResults = true;
    config.outputFolder = 'output';
    config.generatePlots = true;
    config.exportVideo = false;       % Export mission video
    
    %% Safety Parameters
    config.minSafetyAlt = 5;          % Minimum safety altitude (meters)
    config.maxWindSpeed = 10;         % Maximum operational wind speed (m/s)
    config.emergencyLandingEnabled = true;
    
    %% Environmental Parameters (Real-world conditions)
    config.weather = struct();
    config.weather.windSpeed = 2 + rand() * 4;  % Wind speed 2-6 m/s (random)
    config.weather.windDirection = rand() * 360; % Wind direction 0-360 degrees
    config.weather.gustFactor = 0.3;    % Wind gust variation (30%)
    config.weather.temperature = 15 + rand() * 15; % Temperature 15-30°C
    config.weather.humidity = 40 + rand() * 40;    % Humidity 40-80%
    config.weather.airDensity = 1.225 * (1 - 0.0001 * config.weather.temperature); % kg/m³
    config.weather.visibility = 8000 + rand() * 2000; % Visibility 8-10 km
    config.weather.cloudCover = rand() * 0.5;     % Cloud cover 0-50%
    
    %% Air Resistance and Physics
    config.physics = struct();
    config.physics.dragCoefficient = 0.6;  % Drag coefficient for quadcopter
    config.physics.frontalArea = 0.15;     % Frontal area in m²
    config.physics.gravity = 9.81;         % m/s²
    config.physics.airResistance = true;   % Enable air resistance
    config.physics.turbulenceEnabled = true; % Enable turbulence effects
    config.physics.turbulenceIntensity = 0.1; % Low turbulence
    
    %% Create output folder if it doesn't exist
    if config.saveResults && ~exist(config.outputFolder, 'dir')
        mkdir(config.outputFolder);
    end
    
    % Display environmental conditions
    fprintf('Configuration loaded with %d x %d parking grid\n', ...
        config.parkingRows, config.parkingCols);
    fprintf('Environmental Conditions:\n');
    fprintf('  Wind: %.1f m/s from %.0f°\n', config.weather.windSpeed, config.weather.windDirection);
    fprintf('  Temperature: %.1f°C\n', config.weather.temperature);
    fprintf('  Humidity: %.0f%%\n', config.weather.humidity);
    fprintf('  Air Density: %.3f kg/m³\n', config.weather.airDensity);
end