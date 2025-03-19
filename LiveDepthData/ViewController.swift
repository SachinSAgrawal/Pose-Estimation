//
//  ViewController.swift
//  LiveDepthData
//
//  Created by Sachin Agrawal on 6/26/24.
//

import UIKit
import SceneKit
import ARKit
import Accelerate
import simd

class ViewController: UIViewController, ARSessionDelegate, ARSCNViewDelegate {
    @IBOutlet var sceneView: ARSCNView!
    
    let session = ARSession()
    var crosshair: UIView!
    var infoLabel: UILabel!
    var majorAxisNode: SCNNode?
    var rotationNode: SCNNode?
    var pointCloudNodes = [SCNNode]()
    
    // Circular buffer for rotY values along with an index for it
    var rotYBuffer = [Float](repeating: 0.0, count: 30)
    var rotYIndex = 0
    
    // Counter property to throttle point cloud calculations slightly
    private var frameCounter = 0
    
    // MARK: View Did Load
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Set the view's delegate
        sceneView.delegate = self
        sceneView.session = session
        session.delegate = self
        
        // Show statistics such as fps and timing information
        sceneView.showsStatistics = true
        sceneView.debugOptions.insert(.showWorldOrigin)
        sceneView.autoenablesDefaultLighting = true
        
        // Add crosshair to the center of the screen
        addCrosshair()
        
        // Add information label to the top left corner
        addInfoLabel()
        
        // Create a node for the major axis
        majorAxisNode = SCNNode(geometry: SCNCylinder(radius: 0.001, height: 0.05))
        majorAxisNode?.geometry?.firstMaterial?.diffuse.contents = UIColor.magenta
        sceneView.scene.rootNode.addChildNode(majorAxisNode!)
        
        // Create a node for the rotation
        rotationNode = SCNNode(geometry: SCNCylinder(radius: 0.003, height: 0.05))
        rotationNode?.geometry?.firstMaterial?.diffuse.contents = UIColor.orange
        rotationNode?.eulerAngles.x = .pi / 2
        sceneView.scene.rootNode.addChildNode(rotationNode!)
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Center the crosshair
        crosshair.center = view.center
    }
    
    func addCrosshair() {
        let crosshairSize: CGFloat = 155.0
        crosshair = UIView(frame: CGRect(x: 0, y: 0, width: crosshairSize, height: crosshairSize))
        crosshair.backgroundColor = UIColor.gray.withAlphaComponent(0.3)
        crosshair.layer.borderWidth = 1.0
        crosshair.layer.borderColor = UIColor.gray.cgColor
        crosshair.center = view.center
        view.addSubview(crosshair)
    }
    
    func addInfoLabel() {
        infoLabel = UILabel()
        infoLabel.numberOfLines = 0
        infoLabel.textColor = .white
        infoLabel.font = UIFont.systemFont(ofSize: 16)
        infoLabel.shadowColor = UIColor.black
        infoLabel.shadowOffset = CGSize(width: 1.0, height: 1.0)
        view.addSubview(infoLabel)
        
        infoLabel.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            infoLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            infoLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
        ])
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        // Create a session configuration
        let configuration = ARWorldTrackingConfiguration()
        configuration.planeDetection = .horizontal
        
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) {
            configuration.frameSemantics.insert(.sceneDepth)
        } else {
            print("Scene depth not supported on this device.")
        }
        
        // Allow for detection of a marker
        guard let referenceImages = ARReferenceImage.referenceImages(inGroupNamed: "AR Resources", bundle: nil) else {
            fatalError("Missing expected asset catalog resources.")
        }

        configuration.detectionImages = referenceImages
        configuration.maximumNumberOfTrackedImages = 1

        // Run the view's session
        sceneView.session.run(configuration)
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        // Pause the view's session
        sceneView.session.pause()
    }

    // MARK: Marker World Origin

    // Dictionary to hold crosshair nodes for each image anchor
    private var crosshairNodesForAnchors: [ARImageAnchor: [SCNNode]] = [:]

    // Dictionary to hold frame counters and buffer data for each image anchor
    private var crosshairPositionBuffers: [ARImageAnchor: [SIMD3<Float>]] = [:]
    private var frameCounters: [ARImageAnchor: Int] = [:]
    private let bufferSize = 30

    // Override to create and configure nodes for anchors added to the view's session.
    func renderer(_ renderer: SCNSceneRenderer, didAdd node: SCNNode, for anchor: ARAnchor) {
        guard let imageAnchor = anchor as? ARImageAnchor else { return }

        // Initialize the frame counter and buffer for the new anchor
        frameCounters[imageAnchor] = 0
        crosshairPositionBuffers[imageAnchor] = [SIMD3<Float>](repeating: SIMD3<Float>(repeating: 0.0), count: bufferSize)

        // Add a crosshair to the node at the detected image anchor's position
        let crosshairNodes = RenderObjectsModel().createCrosshair(for: imageAnchor.referenceImage)
        crosshairNodes.forEach { node.addChildNode($0) }
        crosshairNodesForAnchors[imageAnchor] = crosshairNodes

        // Begin async task to handle frame processing
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.processFrames(for: imageAnchor)
        }
    }

    // Function to process frames and adjust the transform
    private func processFrames(for imageAnchor: ARImageAnchor) {
        // Check if the anchor and nodes are still valid
        guard let crosshairNodes = crosshairNodesForAnchors[imageAnchor] else { return }

        // Retrieve buffer and frame counter for the current anchor
        if var buffer = crosshairPositionBuffers[imageAnchor], var frameCounter = frameCounters[imageAnchor] {
            // Update buffer with crosshair node positions
            for crosshairNode in crosshairNodes {
                let worldPosition = crosshairNode.worldPosition
                buffer[frameCounter % bufferSize] = SIMD3<Float>(worldPosition)
                print(worldPosition)
                frameCounter += 1
            }

            // Update buffer and frame counter
            crosshairPositionBuffers[imageAnchor] = buffer
            frameCounters[imageAnchor] = frameCounter

            // Calculate average after filling buffer
            if frameCounter >= bufferSize {
                let averagePosition = buffer.reduce(SIMD3<Float>(repeating: 0.0)) { $0 + $1 } / Float(bufferSize)
                print(averagePosition)
                
                // Convert the 4x4 matrix to a 3x3 rotation matrix
                let transform = imageAnchor.transform
                let rotationMatrix = matrix3x3(from: transform)
                let rotation = eulerAngles(from: rotationMatrix)

                // Create a new matrix with only y rotation
                let yRotMatrix = createYRotationMatrix(from: rotation.y)
                var newTransformMatrix = matrix_identity_float4x4
                newTransformMatrix.columns.0 = SIMD4<Float>(yRotMatrix.columns.0.x, yRotMatrix.columns.0.y, yRotMatrix.columns.0.z, 0.0)
                newTransformMatrix.columns.1 = SIMD4<Float>(yRotMatrix.columns.1.x, yRotMatrix.columns.1.y, yRotMatrix.columns.1.z, 0.0)
                newTransformMatrix.columns.2 = SIMD4<Float>(yRotMatrix.columns.2.x, yRotMatrix.columns.2.y, yRotMatrix.columns.2.z, 0.0)

                // Compute the translation vector
                let translation = SIMD3<Float>(transform.columns.3.x, transform.columns.3.y, transform.columns.3.z)

                // Calculate the distance between averagePosition and translation
                let distance = length(translation - averagePosition)
                print("Distance: \(distance)")

                // Decide which position to use
                let finalPosition: SIMD3<Float>
                if distance > 0.1 {
                    finalPosition = translation
                } else {
                    finalPosition = averagePosition
                }

                // Update the new transform matrix with the final position
                newTransformMatrix.columns.3 = SIMD4<Float>(finalPosition.x, finalPosition.y, finalPosition.z, 1.0)

                // Move the crosshair using the new transform matrix
                adjustTransformToClosestPlane(for: imageAnchor, newTransform: newTransformMatrix)
                
                // Run any code related to the marker being found
                DispatchQueue.main.async { [self] in
                    runWhenMarkerFound()
                }

                // Optionally clear or stop using the buffer if no longer needed
                crosshairPositionBuffers[imageAnchor] = nil
                frameCounters[imageAnchor] = nil
            } else {
                // Continue processing frames if buffer is not full yet
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    self.processFrames(for: imageAnchor)
                }
            }
        }
    }

    // Helper function to find the closest plane and adjust the world origin
    func adjustTransformToClosestPlane(for imageAnchor: ARImageAnchor, newTransform: matrix_float4x4) {
        guard let frame = sceneView.session.currentFrame else { return }

        var closestPlaneY: Float?
        var minYDifference: Float = .greatestFiniteMagnitude

        // Iterate over detected planes
        for planeAnchor in frame.anchors.compactMap({ $0 as? ARPlaneAnchor }) {
            let planePosition = SIMD3<Float>(planeAnchor.transform.columns.3.x, planeAnchor.transform.columns.3.y, planeAnchor.transform.columns.3.z)
            let imageAnchorPosition = SIMD3<Float>(imageAnchor.transform.columns.3.x, imageAnchor.transform.columns.3.y, imageAnchor.transform.columns.3.z)
            
            // Determine the Y position difference
            let yDifference = abs(planePosition.y - imageAnchorPosition.y)
            print("Y Difference: \(yDifference)")

            if yDifference < minYDifference {
                minYDifference = yDifference
                closestPlaneY = planePosition.y
                print("New closest plane found")
            }
        }

        // Check if the closest plane is within the threshold
        if let closestPlaneY = closestPlaneY, minYDifference <= 0.1 {
            var adjustedTransform = newTransform
            adjustedTransform.columns.3.y = closestPlaneY
            print("Snapped to nearby plane")
            DispatchQueue.main.async {
                self.sceneView.session.setWorldOrigin(relativeTransform: adjustedTransform)
            }
        } else {
            print("Not snapped to a plane")
            DispatchQueue.main.async {
                self.sceneView.session.setWorldOrigin(relativeTransform: newTransform)
            }
        }
    }

    // Helper function to convert a float4x4 matrix to a float3x3 matrix
    func matrix3x3(from matrix: matrix_float4x4) -> matrix_float3x3 {
        return matrix_float3x3(
            columns: (
                SIMD3<Float>(matrix.columns.0.x, matrix.columns.0.y, matrix.columns.0.z),
                SIMD3<Float>(matrix.columns.1.x, matrix.columns.1.y, matrix.columns.1.z),
                SIMD3<Float>(matrix.columns.2.x, matrix.columns.2.y, matrix.columns.2.z)
            )
        )
    }

    // Helper function to extract Euler angles from a rotation matrix
    func eulerAngles(from rotationMatrix: matrix_float3x3) -> SIMD3<Float> {
        let pitch = atan2(rotationMatrix[1][2], rotationMatrix[2][2])
        let yaw = atan2(-rotationMatrix[0][2], sqrt(rotationMatrix[1][2] * rotationMatrix[1][2] + rotationMatrix[2][2] * rotationMatrix[2][2]))
        let roll = atan2(rotationMatrix[0][1], rotationMatrix[0][0])

        return SIMD3<Float>(pitch * 180 / .pi, yaw * 180 / .pi, roll * 180 / .pi)
    }

    // Helper function to create a rotation matrix from a y Euler angle
    func createYRotationMatrix(from yEulerAngle: Float) -> matrix_float3x3 {
        let angle = yEulerAngle * .pi / 180.0
        let cosAngle = cos(angle)
        let sinAngle = sin(angle)

        return matrix_float3x3(
            columns: (
                SIMD3<Float>(cosAngle, 0, -sinAngle),
                SIMD3<Float>(0, 1, 0),
                SIMD3<Float>(sinAngle, 0, cosAngle)
            )
        )
    }
    
    func runWhenMarkerFound() {
        print("Found!")
    }
    
    /*
    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        guard let frame = sceneView.session.currentFrame else { return }

        // Iterate through all crosshair nodes and update their positions
        for (imageAnchor, crosshairNodes) in crosshairNodesForAnchors {
            guard let anchorNode = sceneView.node(for: imageAnchor) else { continue }

            // Read and use the crosshair node positions
            for crosshairNode in crosshairNodes {
                let worldPosition = crosshairNode.worldPosition
                // Process the position data as needed
                print(worldPosition)
            }
        }
    }
    */
    
    // MARK: View Delegate
    
    func session(_ session: ARSession, didFailWithError error: Error) {
        // Present an error message to the user
        print("Session failed: \(error.localizedDescription)")
    }
    
    func sessionWasInterrupted(_ session: ARSession) {
        // Inform the user that the session has been interrupted, for example, by presenting an overlay
        print("Session was interrupted")
    }
    
    func sessionInterruptionEnded(_ session: ARSession) {
        // Reset tracking and/or remove existing anchors if consistent tracking is required
        print("Session interruption ended")
    }
    
    // MARK: Point Clouds
    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        frameCounter += 1
        
        // Run point cloud scanning logic every other frame to decrease heat produced by device
        if frameCounter % 2 == 0 {
            guard let sceneDepth = frame.sceneDepth else {
                print("No scene depth available")
                return
            }
            
            let depthMap = sceneDepth.depthMap
            
            // Set the point cloud area to be a grid in the center of the screen
            let gridWidth = 51
            let gridHeight = 51
            let width = CVPixelBufferGetWidth(depthMap)
            let height = CVPixelBufferGetHeight(depthMap)
            let centerX = width / 2
            let centerY = height / 2
            
            // Compute average depth and center point over the grid
            var totalDepth: Float = 0.0
            var depthCount = 0
            var totalWorldPoint = SIMD3<Float>(0, 0, 0)
            var worldPointCount = 0
            
            CVPixelBufferLockBaseAddress(depthMap, .readOnly)
            let baseAddress = CVPixelBufferGetBaseAddress(depthMap)!
            let depthPointer = baseAddress.assumingMemoryBound(to: Float32.self)
            
            // Get the camera intrinsics and normalize them
            let camera = frame.camera
            var intrinsics = camera.intrinsics
            let referenceDimensions = camera.imageResolution
            let ratio = Float(referenceDimensions.width) / Float(width)
            intrinsics.columns.0[0] /= ratio
            intrinsics.columns.1[1] /= ratio
            intrinsics.columns.2[0] /= ratio
            intrinsics.columns.2[1] /= ratio

            // Get the view matrix for the desired orientation
            let viewMatrix = frame.camera.viewMatrix(for: .landscapeLeft)

            // Apply mirror transformation to correct the mirroring issue
            let mirrorTransform = float4x4(
                SIMD4<Float>(1, 0, 0, 0),
                SIMD4<Float>(0, -1, 0, 0),
                SIMD4<Float>(0, 0, 1, 0),
                SIMD4<Float>(0, 0, 0, 1)
            )

            // Invert and mirror the view matrix
            let mirroredViewMatInverted = (mirrorTransform * viewMatrix).inverse
            
            // Initialize an array to hold the filtered world points
            var clusteredPoints = [SIMD3<Float>]()
            
            // Clear existing point cloud nodes
            for node in pointCloudNodes {
                node.removeFromParentNode()
            }
            pointCloudNodes.removeAll()

            // MARK: LiDAR Depth
            
            // Iterate through each point in the fixed grid
            for y in stride(from: centerY - gridHeight / 2, to: centerY + gridHeight / 2, by: 2) {
                for x in stride(from: centerX - gridWidth / 2, to: centerX + gridWidth / 2, by: 2) {
                    // Calculate the depth at that point
                    let depthValue = depthPointer[y * width + x]
                    totalDepth += depthValue
                    depthCount += 1
                    
                    // Use the depth to calculate that point's real world position
                    let worldPoint = worldPoint(cameraPoint: SIMD2(Float(x), Float(y)), eyeDepth: depthValue, cameraIntrinsicsInversed: intrinsics.inverse, viewMatrixInversed: mirroredViewMatInverted)
                    
                    // Allow for a slight tolerance
                    if worldPoint.y >= 0.003 {
                        totalWorldPoint += worldPoint
                        worldPointCount += 1
                        clusteredPoints.append(worldPoint) // Add the filtered point to the array
                        
                        // Create a sphere geometry for the point
                        let sphere = SCNSphere(radius: 0.001)
                        let sphereNode = SCNNode(geometry: sphere)
                        sphereNode.position = SCNVector3(worldPoint)
                        sphereNode.geometry?.firstMaterial?.diffuse.contents = UIColor.yellow
                        sceneView.scene.rootNode.addChildNode(sphereNode)
                        pointCloudNodes.append(sphereNode)
                    }
                }
            }
            
            CVPixelBufferUnlockBaseAddress(depthMap, .readOnly)
            
            let averageDepth = totalDepth / Float(depthCount)
            let threshold: Int = 50
            var rotY: Float = 0
            
            // Calculate the average world point assuming enough points are above the plane
            let averageWorldPoint = worldPointCount > threshold ? totalWorldPoint / Float(worldPointCount) : SIMD3<Float>(0, 0, 0)
            
            // MARK: Major Axis
            
            // Calculate the major and minor axes if enough points are collected
            if worldPointCount > threshold {
                if let majorAxis = calculatePoseOfCluster2D(points: clusteredPoints) {
                    // Update the major axis node's position and orientation
                    rotationNode?.position = SCNVector3(averageWorldPoint)
                    majorAxisNode?.position = SCNVector3(averageWorldPoint)
                    majorAxisNode?.look(at: SCNVector3(averageWorldPoint + majorAxis), up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 0, 1))
                    rotY = majorAxisNode?.eulerAngles.y ?? 0
                    rotY -= .pi / 2
                }
            }
            
            // Convert the depth to different units
            let depthInMeters = averageDepth
            let depthInCentimeters = averageDepth * 100
            let depthInFeet = averageDepth * 3.28084
            let depthInInches = depthInFeet * 12
            
            // And then format them
            let formattedDepthInMeters = String(format: "%.3f", depthInMeters)
            let formattedDepthInCentimeters = String(format: "%.2f", depthInCentimeters)
            let formattedDepthInFeet = String(format: "%.2f", depthInFeet)
            let formattedDepthInInches = String(format: "%.1f", depthInInches)
            
            let formattedAverageWorldPoint = "(\(String(format: "%.3f", averageWorldPoint.x)), \(String(format: "%.3f", averageWorldPoint.y)), \(String(format: "%.3f", averageWorldPoint.z)))"
            
            // Update circular buffer for rotY
            rotYBuffer[rotYIndex] = rotY
            rotYIndex = (rotYIndex + 1) % 30 // Move to the next index, wrapping around
            
            // Calculate running average of rotY
            let averageRotY = rotYBuffer.reduce(0, +) / Float(rotYBuffer.count)
            
            // Update the rotation node's euler angle with the average
            rotationNode?.eulerAngles.y = averageRotY
            
            // Update the on screen text
            infoLabel.text = """
            Depth:
            \(formattedDepthInMeters) m
            \(formattedDepthInCentimeters) cm
            \(formattedDepthInFeet) ft
            \(formattedDepthInInches) in
            
            World Point:
            \(formattedAverageWorldPoint)
            
            Point Count:
            \(worldPointCount)/\(((gridWidth-1)/2)*((gridWidth-1)/2))
            
            Threshold:
            \(threshold)
            
            Rotation:
            \(String(format: "%.1f", averageRotY * 180 / .pi))˚
            """
        }
    }
    
    // Takes in the point on screen, depth from LiDAR, and orientation of the device to calculate the world position
    func worldPoint(cameraPoint: SIMD2<Float>, eyeDepth: Float, cameraIntrinsicsInversed: simd_float3x3, viewMatrixInversed: simd_float4x4) -> SIMD3<Float> {
        let localPoint = cameraIntrinsicsInversed * simd_float3(cameraPoint, 1) * -eyeDepth
        let worldPoint = viewMatrixInversed * simd_float4(localPoint, 1)
        return (worldPoint / worldPoint.w)[SIMD3(0,1,2)]
    }
    
    // MARK: Cluster Pose

    // Function to calculate the outer product of two SIMD3<Float> vectors
    func outerProduct2D(_ a: SIMD2<Float>, _ b: SIMD2<Float>) -> float2x2 {
        return float2x2(
            SIMD2<Float>(a.x * b.x, a.x * b.y),
            SIMD2<Float>(a.y * b.x, a.y * b.y)
        )
    }
    
    // Function to calculate the major axis of a point cloud
    func calculatePoseOfCluster2D(points: [SIMD3<Float>]) -> SIMD3<Float>? {
        let pointCount = points.count
        guard pointCount > 0 else { return nil }

        // Compute the mean of the points
        let mean = points.reduce(SIMD3<Float>(0, 0, 0), +) / Float(pointCount)
        
        // Center the points around the mean
        let centeredPoints = points.map { $0 - mean }

        // Extract XZ components
        let xzPoints = centeredPoints.map { SIMD2<Float>($0.x, $0.z) }

        // Calculate mean of X and Z components
        let xSum = xzPoints.map { $0.x }.reduce(0, +)
        let zSum = xzPoints.map { $0.y }.reduce(0, +)
        
        let xMean = xSum / Float(xzPoints.count)
        let zMean = zSum / Float(xzPoints.count)

        // Calculate variance of X and Z components
        var xVarianceSum: Float = 0
        var zVarianceSum: Float = 0

        for point in xzPoints {
            let xDiff = point.x - xMean
            let zDiff = point.y - zMean
            xVarianceSum += xDiff * xDiff
            zVarianceSum += zDiff * zDiff
        }

        let xVariance = xVarianceSum / Float(xzPoints.count - 1)
        let zVariance = zVarianceSum / Float(xzPoints.count - 1)

        // Calculate standard deviation
        let xStdDev = sqrt(xVariance)
        let zStdDev = sqrt(zVariance)

        // Filter out extreme XZ points (e.g., points more than 2 std devs away from the mean)
        let filteredXZPoints = xzPoints.filter { abs($0.x - xMean) < 2 * xStdDev && abs($0.y - zMean) < 2 * zStdDev }

        guard filteredXZPoints.count > 1 else { return nil }

        // Compute covariance matrix
        var covarianceMatrix = float2x2()
        for point in filteredXZPoints {
            let outer = outerProduct2D(point, point)
            covarianceMatrix += outer
        }
        covarianceMatrix = covarianceMatrix.scaled(by: 1 / Float(filteredXZPoints.count - 1))

        // Eigenvalue decomposition
        var eigenvalues = [Float](repeating: 0.0, count: 2)
        var eigenvectors = [Float](repeating: 0.0, count: 4)

        var flatCovarianceMatrix = [
            covarianceMatrix.columns.0.x, covarianceMatrix.columns.0.y,
            covarianceMatrix.columns.1.x, covarianceMatrix.columns.1.y
        ]
        
        // Perform eigenvalue decomposition
        var N: Int32 = 2
        var lwork: Int32 = -1
        var info: Int32 = 0
        var workspaceQuery: Float = 0.0

        // Query the optimal workspace size
        ssyev_("V", "U", &N, &flatCovarianceMatrix, &N, &eigenvalues, &workspaceQuery, &lwork, &info)
        
        lwork = Int32(workspaceQuery)
        var workspace = [Float](repeating: 0.0, count: Int(lwork))
        
        // Actual eigenvalue decomposition
        ssyev_("V", "U", &N, &flatCovarianceMatrix, &N, &eigenvalues, &workspace, &lwork, &info)
        
        if info != 0 {
            return nil
        }

        // Extract the eigenvectors
        for i in 0..<4 {
            eigenvectors[i] = flatCovarianceMatrix[i]
        }

        // Extract the major axis in the XZ plane
        let majorAxis2D = SIMD3<Float>(eigenvectors[0], 0, eigenvectors[2])
        let projections = filteredXZPoints.map { dot($0, SIMD2<Float>(majorAxis2D.x, majorAxis2D.z)) }
        let projectionSum = projections.reduce(0, +)

        // Ensure consistent direction of the major axis
        if projectionSum < 0 {
            return -majorAxis2D
        }

        return majorAxis2D
    }
}

extension float2x2 {
    func scaled(by scalar: Float) -> float2x2 {
        return float2x2(
            columns.0 / scalar,
            columns.1 / scalar
        )
    }
}
