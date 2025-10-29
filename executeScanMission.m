function detectionResults = executeScanMission(uav, uavState, flightPath, ...
                                                        parkingArea, config, fig)
%% executeScanMission - Executes scanning mission with dynamic planning and environmental effects
% Input: uav - UAV model
%        uavState - current UAV state
%        flightPath - initial waypoints
%        parkingArea - parking area structure
%        config - configuration
%        fig - figure handles
% Output: detectionResults - structure with detection data

    fprintf('  Starting area scan with dynamic path planning...\n');
    fprintf('  Environmental conditions: Wind %.1f m/s, Temp %.1f°C\n', ...
            config.weather.windSpeed, config.weather.temperature);
    
    % Initialize results structure
    detectionResults = struct();
    detectionResults.timestamps = [];
    detectionResults.positions = [];
    detectionResults.detectedSlots = [];
    detectionResults.confidence = [];
    detectionResults.windEffects = [];
    detectionResults.pathAdjustments = 0;
    
    % Initialize tracking
    trajectoryX = uavState.position(1);
    trajectoryY = uavState.position(2);
    trajectoryZ = uavState.position(3);
    
    totalDetections = 0;
    visitedWaypoints = [];
    
    % Skip first two waypoints (start and takeoff transition)
    allWaypoints = flightPath(3:end, :);
    
    % Dynamic mission loop
    wpCount = 0;
    maxWaypoints = size(allWaypoints, 1) * 2; % Safety limit
    
    while wpCount < maxWaypoints
        % Dynamically plan next waypoint
        if config.dynamicReplanning && ~isempty(visitedWaypoints)
            targetWaypoint = planNextWaypoint(uavState, parkingArea, ...
                                             allWaypoints, visitedWaypoints, config);
        else
            % Use sequential path
            if wpCount + 1 > size(allWaypoints, 1)
                break;
            end
            targetWaypoint = allWaypoints(wpCount + 1, :);
        end
        
        % Check if mission complete
        if isempty(targetWaypoint)
            fprintf('  All areas scanned! Returning to base...\n');
            break;
        end
        
        wpCount = wpCount + 1;
        visitedWaypoints = [visitedWaypoints; targetWaypoint];
        
        % Update visualization to show visited waypoint
        if strcmp(config.pathType, 'adaptive')
            axes(fig.ax3d);
            scatter3(targetWaypoint(1), targetWaypoint(2), targetWaypoint(3), ...
                    100, 'mo', 'filled', 'MarkerEdgeColor', 'k', 'LineWidth', 1.5);
        end
        
        fprintf('  Waypoint %d: [%.1f, %.1f, %.1f]\n', ...
                wpCount, targetWaypoint(1), targetWaypoint(2), targetWaypoint(3));
        
        % Move to waypoint with environmental effects
        [uavState, trajX, trajY, trajZ, windEffect] = moveToWaypointWithPhysics(...
                                                         uav, uavState, targetWaypoint, ...
                                                         config, fig, ...
                                                         trajectoryX, trajectoryY, trajectoryZ);
        
        trajectoryX = trajX;
        trajectoryY = trajY;
        trajectoryZ = trajZ;
        
        % Store wind effect data
        detectionResults.windEffects = [detectionResults.windEffects; windEffect];
        
        % Check for significant drift due to wind
        actualPos = uavState.position(1:2);
        targetPos = targetWaypoint(1:2);
        drift = norm(actualPos - targetPos);
        
        if drift > 2.0
            fprintf('    Wind drift detected: %.1f m\n', drift);
            detectionResults.pathAdjustments = detectionResults.pathAdjustments + 1;
        end
        
        % Hover and scan at waypoint
        fprintf('    Scanning area...\n');
        
        % Detect visible parking slots
        [visibleSlots, detections] = detectParkingSlots(uavState.position, ...
                                                        parkingArea, config);
        
        if ~isempty(visibleSlots)
            totalDetections = totalDetections + size(visibleSlots, 1);
            
            % Update detection results
            detectionResults.timestamps = [detectionResults.timestamps; uavState.flightTime];
            detectionResults.positions = [detectionResults.positions; uavState.position];
            detectionResults.detectedSlots = [detectionResults.detectedSlots; visibleSlots];
            detectionResults.confidence = [detectionResults.confidence; detections.confidence];
            
            % Update parking area detection matrix
            for i = 1:size(visibleSlots, 1)
                row = visibleSlots(i, 1);
                col = visibleSlots(i, 2);
                parkingArea.detectedOccupancy(row, col) = detections.occupancy(i);
                parkingArea.confidenceMatrix(row, col) = max(parkingArea.confidenceMatrix(row, col), ...
                                                             detections.confidence(i));
            end
            
            % Update detection visualization
            updateDetectionDisplay(fig, parkingArea);
            
            fprintf('    Detected %d slots (Total: %d/%d)\n', ...
                    size(visibleSlots, 1), totalDetections, parkingArea.numSlots);
        end
        
        % Hover time (adjusted for wind)
        hoverTime = config.hoverTime;
        if config.weather.windSpeed > 6
            hoverTime = hoverTime * 1.2; % Need more time to stabilize in high wind
        end
        pause(hoverTime * config.animationSpeed);
        
        % Update battery (environmental effects)
        batteryDrain = calculateBatteryDrain(config, windEffect.avgDrift);
        uavState.batteryLevel = uavState.batteryLevel - batteryDrain;
        
        % Check battery level for safety
        if uavState.batteryLevel < 15
            fprintf('  WARNING: Low battery (%.1f%%)! Returning to base...\n', ...
                    uavState.batteryLevel);
            break;
        end
        
        % Calculate coverage percentage
        scanned = sum(~isnan(parkingArea.detectedOccupancy(:)));
        coveragePercent = (scanned / parkingArea.numSlots) * 100;
        
        % Status update
        statusText = sprintf('Status: SCANNING | Coverage: %.0f%% | Detected: %d/%d | Battery: %.0f%% | Wind: %.1fm/s', ...
                           coveragePercent, totalDetections, parkingArea.numSlots, ...
                           uavState.batteryLevel, config.weather.windSpeed);
        annotation(fig.main, 'textbox', [0.02, 0.95, 0.85, 0.04], ...
                  'String', statusText, 'EdgeColor', 'none', ...
                  'FontSize', 10, 'FontWeight', 'bold', ...
                  'BackgroundColor', [0.8, 1, 0.8]);
        drawnow;
        
        % Check if coverage is sufficient
        if coveragePercent >= 95
            fprintf('  Excellent coverage achieved (%.1f%%)! Mission successful.\n', coveragePercent);
            break;
        end
    end
    
    % Store final parking area state
    detectionResults.parkingArea = parkingArea;
    detectionResults.totalDetections = totalDetections;
    detectionResults.finalBattery = uavState.batteryLevel;
    detectionResults.totalFlightTime = uavState.flightTime;
    detectionResults.waypointsVisited = wpCount;
    
    fprintf('  Scan mission complete!\n');
    fprintf('  Total slots detected: %d/%d\n', totalDetections, parkingArea.numSlots);
    fprintf('  Waypoints visited: %d\n', wpCount);
    fprintf('  Path adjustments due to wind: %d\n', detectionResults.pathAdjustments);
end

function drain = calculateBatteryDrain(config, windDrift)
    % Calculate battery drain based on environmental conditions
    
    baseDrain = 0.5; % Base drain per waypoint
    
    % Wind effect - more wind = more power to stabilize
    windFactor = 1 + (config.weather.windSpeed / 10) * 0.3;
    
    % Drift effect - compensation uses extra power
    driftFactor = 1 + (windDrift / 5) * 0.2;
    
    % Temperature effect - batteries drain faster in cold
    tempFactor = 1;
    if config.weather.temperature < 15
        tempFactor = 1.1;
    elseif config.weather.temperature > 30
        tempFactor = 1.15; % Also drain faster in heat
    end
    
    drain = baseDrain * windFactor * driftFactor * tempFactor;
end

function [uavState, trajX, trajY, trajZ, windEffect] = moveToWaypointWithPhysics(...
                                                          uav, uavState, target, config, fig, trajX, trajY, trajZ)
    % Move UAV to target waypoint with environmental physics
    dt = config.timeStep;
    speed = config.cruiseSpeed;
    
    % Wind parameters
    windSpeed = config.weather.windSpeed;
    windDir = deg2rad(config.weather.windDirection);
    windVelocity = [windSpeed * cos(windDir), windSpeed * sin(windDir), 0];
    
    % Initialize wind effect tracking
    totalDrift = 0;
    driftCount = 0;
    
    while norm(uavState.position - target) > 0.5
        % Calculate direction
        direction = target - uavState.position;
        distance = norm(direction);
        direction = direction / distance;
        
        % Desired velocity
        desiredVelocity = direction * speed;
        
        % Apply wind effect
        if config.physics.airResistance
            % Wind pushes UAV off course
            windEffect = windVelocity * dt * 0.5; % 50% wind effect
            
            % Add turbulence
            if config.physics.turbulenceEnabled
                turbulence = (rand(1, 3) - 0.5) * config.physics.turbulenceIntensity;
                windEffect = windEffect + turbulence;
            end
            
            % Apply gust factor (random variation)
            gustMultiplier = 1 + (rand() - 0.5) * config.weather.gustFactor;
            windEffect = windEffect * gustMultiplier;
            
            % UAV compensates but not perfectly
            actualVelocity = desiredVelocity + windEffect * 0.3;
            
            % Track drift
            drift = norm(windEffect);
            totalDrift = totalDrift + drift;
            driftCount = driftCount + 1;
        else
            actualVelocity = desiredVelocity;
        end
        
        % Calculate air resistance
        if config.physics.airResistance
            airSpeed = norm(actualVelocity);
            dragForce = 0.5 * config.weather.airDensity * config.physics.dragCoefficient * ...
                       config.physics.frontalArea * airSpeed^2;
            
            % Reduce velocity slightly due to drag
            if airSpeed > 0
                dragAccel = dragForce / uav.mass;
                actualVelocity = actualVelocity * (1 - dragAccel * dt / airSpeed * 0.1);
            end
        end
        
        % Update position
        step = min(norm(actualVelocity) * dt, distance);
        moveDir = actualVelocity / norm(actualVelocity);
        uavState.position = uavState.position + moveDir * step;
        uavState.velocity = actualVelocity;
        uavState.flightTime = uavState.flightTime + dt;
        uavState.distanceTraveled = uavState.distanceTraveled + step;
        
        % Update trajectory
        trajX = [trajX, uavState.position(1)];
        trajY = [trajY, uavState.position(2)];
        trajZ = [trajZ, uavState.position(3)];
        
        % Update visualization
        set(fig.uavMarker, 'XData', uavState.position(1), ...
                           'YData', uavState.position(2), ...
                           'ZData', uavState.position(3));
        set(fig.trajectory, 'XData', trajX, 'YData', trajY, 'ZData', trajZ);
        
        % Update FOV
        fovPoints = calculateFOV(uavState.position, config.cameraFOV, 20);
        set(fig.fovIndicator, 'XData', fovPoints(:,1), ...
                              'YData', fovPoints(:,2), ...
                              'ZData', fovPoints(:,3));
        
        drawnow;
        
        if config.realTimeDisplay
            pause(dt * config.animationSpeed);
        end
    end
    
    % Final position adjustment to target
    uavState.position = target;
    
    % Calculate average drift
    windEffect = struct();
    windEffect.avgDrift = totalDrift / max(driftCount, 1);
    windEffect.totalDrift = totalDrift;
end

function fovPoints = calculateFOV(position, fovAngle, numPoints)
    altitude = position(3);
    if altitude < 1
        fovPoints = [];
        return;
    end
    
    fovRad = deg2rad(fovAngle / 2);
    radius = altitude * tan(fovRad);
    
    theta = linspace(0, 2*pi, numPoints);
    x = position(1) + radius * cos(theta);
    y = position(2) + radius * sin(theta);
    z = zeros(size(theta));
    
    fovPoints = [[x', y', z']; repmat(position, numPoints, 1)];
end

function updateDetectionDisplay(fig, parkingArea)
    % Update detection results display
    detectionMatrix = parkingArea.detectedOccupancy';
    detectionMatrix(isnan(detectionMatrix)) = 0.5; % Unscanned = 0.5
    
    set(fig.detectionImage, 'CData', detectionMatrix);
    drawnow;
end