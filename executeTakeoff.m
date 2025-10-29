function uavState = executeTakeoff(uav, config, fig)
%% executeTakeoff - Executes UAV takeoff sequence with visualization
% Input: uav - UAV model structure
%        config - configuration structure
%        fig - figure structure with handles
% Output: uavState - updated UAV state

    uavState = uav;
    targetAltitude = config.takeoffAltitude;
    verticalSpeed = config.verticalSpeed;
    dt = config.timeStep;
    
    fprintf('  Initiating takeoff sequence...\n');
    fprintf('  Target altitude: %.1f m\n', targetAltitude);
    
    % Pre-takeoff checks
    fprintf('  Pre-flight checks: ');
    pause(0.5);
    fprintf('OK\n');
    
    % Rotor startup
    fprintf('  Rotor startup: ');
    for i = 1:4
        fprintf('.');
        pause(0.2);
    end
    fprintf(' Complete\n');
    
    % Vertical ascent
    fprintf('  Ascending to target altitude...\n');
    
    currentAltitude = 0;
    timeElapsed = 0;
    trajectoryX = [];
    trajectoryY = [];
    trajectoryZ = [];
    
    while currentAltitude < targetAltitude
        % Update altitude
        currentAltitude = currentAltitude + verticalSpeed * dt;
        if currentAltitude > targetAltitude
            currentAltitude = targetAltitude;
        end
        
        % Update UAV state
        uavState.position = [uavState.position(1), uavState.position(2), currentAltitude];
        uavState.velocity = [0, 0, verticalSpeed];
        timeElapsed = timeElapsed + dt;
        
        % Store trajectory
        trajectoryX = [trajectoryX, uavState.position(1)];
        trajectoryY = [trajectoryY, uavState.position(2)];
        trajectoryZ = [trajectoryZ, uavState.position(3)];
        
        % Update visualization every 10 steps for smooth animation
        if mod(round(timeElapsed/dt), 5) == 0
            updateVisualization(fig, uavState, trajectoryX, trajectoryY, trajectoryZ);
            
            % Update status
            statusText = sprintf('Status: TAKEOFF | Altitude: %.1f/%.1f m | Time: %.1fs', ...
                               currentAltitude, targetAltitude, timeElapsed);
            annotation(fig.main, 'textbox', [0.02, 0.95, 0.5, 0.04], ...
                      'String', statusText, 'EdgeColor', 'none', ...
                      'FontSize', 11, 'FontWeight', 'bold', ...
                      'BackgroundColor', [1, 1, 0.8]);
            
            drawnow;
        end
        
        % Real-time pause
        if config.realTimeDisplay
            pause(dt * config.animationSpeed);
        end
    end
    
    % Stabilize at altitude
    fprintf('  Target altitude reached: %.1f m\n', currentAltitude);
    fprintf('  Stabilizing...\n');
    
    for i = 1:3
        pause(0.3);
        fprintf('  .');
    end
    fprintf(' Stable\n');
    
    % Update final state
    uavState.flightTime = timeElapsed;
    uavState.cameraActive = true;
    
    % Battery consumption (simplified)
    powerUsed = (timeElapsed / 3600) * uavState.powerConsumption; % Wh
    batteryUsed = (powerUsed / (uavState.batteryCapacity / 1000 * 3.7)) * 100;
    uavState.batteryLevel = uavState.batteryLevel - batteryUsed;
    
    fprintf('  Takeoff complete!\n');
    fprintf('  Battery remaining: %.1f%%\n', uavState.batteryLevel);
    fprintf('  Flight time: %.1f seconds\n', timeElapsed);
end

function updateVisualization(fig, uavState, trajX, trajY, trajZ)
    % Update UAV marker position
    set(fig.uavMarker, 'XData', uavState.position(1), ...
                       'YData', uavState.position(2), ...
                       'ZData', uavState.position(3));
    
    % Update trajectory
    if ~isempty(trajX)
        set(fig.trajectory, 'XData', trajX, 'YData', trajY, 'ZData', trajZ);
    end
    
    % Draw camera FOV cone
    if uavState.position(3) > 1
        fovPoints = calculateFOV(uavState.position, 60, 20);
        set(fig.fovIndicator, 'XData', fovPoints(:,1), ...
                              'YData', fovPoints(:,2), ...
                              'ZData', fovPoints(:,3));
    end
end

function fovPoints = calculateFOV(position, fovAngle, numPoints)
    % Calculate FOV cone visualization
    altitude = position(3);
    fovRad = deg2rad(fovAngle / 2);
    radius = altitude * tan(fovRad);
    
    theta = linspace(0, 2*pi, numPoints);
    x = position(1) + radius * cos(theta);
    y = position(2) + radius * sin(theta);
    z = zeros(size(theta));
    
    % Create cone lines
    fovPoints = [repmat(position, numPoints, 1); [x', y', z']];
end