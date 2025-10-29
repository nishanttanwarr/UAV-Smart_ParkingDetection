function uav = createUAVModel(config)
%% createUAVModel - Creates UAV model with physical properties
% Input: config - configuration structure
% Output: uav - UAV model structure

    uav = struct();
    
    % Physical properties
    uav.mass = config.uavMass;
    uav.rotorCount = config.rotorCount;
    uav.rotorRadius = 0.15; % meters
    
    % Initial position (center of parking area, on ground)
    uav.position = [0, 0, 0]; % [x, y, z]
    uav.velocity = [0, 0, 0];
    uav.acceleration = [0, 0, 0];
    
    % Orientation (roll, pitch, yaw in degrees)
    uav.orientation = [0, 0, 0];
    
    % Battery (simplified model)
    uav.batteryLevel = 100; % percentage
    uav.batteryCapacity = 5000; % mAh
    uav.powerConsumption = 15; % Watts average
    
    % Flight limits
    uav.maxSpeed = 15; % m/s
    uav.maxVerticalSpeed = config.verticalSpeed;
    uav.maxAltitude = 50; % meters
    
    % Sensor status
    uav.cameraActive = false;
    uav.gpsActive = true;
    uav.imuActive = true;
    
    % Mission parameters
    uav.flightTime = 0;
    uav.distanceTraveled = 0;
    uav.currentWaypoint = 0;
    
    % Create visual representation (for plotting)
    uav.vertices = createQuadcopterVertices(uav.rotorRadius);
    
    fprintf('  UAV Type: Quadcopter\n');
    fprintf('  Mass: %.2f kg\n', uav.mass);
    fprintf('  Max Speed: %.1f m/s\n', uav.maxSpeed);
    fprintf('  Battery: %d%%\n', uav.batteryLevel);
end

function vertices = createQuadcopterVertices(rotorRadius)
    % Create vertices for quadcopter visualization
    % Body (square)
    bodySize = 0.3;
    body = [-bodySize, -bodySize, 0;
            bodySize, -bodySize, 0;
            bodySize, bodySize, 0;
            -bodySize, bodySize, 0;
            -bodySize, -bodySize, 0];
    
    % Arms
    armLength = rotorRadius * 4;
    arm1 = [0, 0, 0; armLength, armLength, 0];
    arm2 = [0, 0, 0; armLength, -armLength, 0];
    arm3 = [0, 0, 0; -armLength, armLength, 0];
    arm4 = [0, 0, 0; -armLength, -armLength, 0];
    
    % Rotors (circles)
    theta = linspace(0, 2*pi, 20);
    rotorX = rotorRadius * cos(theta);
    rotorY = rotorRadius * sin(theta);
    
    rotor1 = [armLength + rotorX', armLength + rotorY', zeros(20, 1)];
    rotor2 = [armLength + rotorX', -armLength + rotorY', zeros(20, 1)];
    rotor3 = [-armLength + rotorX', armLength + rotorY', zeros(20, 1)];
    rotor4 = [-armLength + rotorX', -armLength + rotorY', zeros(20, 1)];
    
    vertices.body = body;
    vertices.arms = {arm1, arm2, arm3, arm4};
    vertices.rotors = {rotor1, rotor2, rotor3, rotor4};
end