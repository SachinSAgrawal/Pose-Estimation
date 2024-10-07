//
//  RenderObjects.swift
//  LiveDepthData
//
//  Created by Sachin Agrawal on 9/16/24.
//

import Foundation
import ARKit

class RenderObjectsModel {
    // Crosshair for ArUco maker
    func createCrosshair(for referenceImage: ARReferenceImage) -> [SCNNode] {
        var crosshairNodes: [SCNNode] = []
        
        let plane1 = SCNBox(width: referenceImage.physicalSize.width / 5, height: referenceImage.physicalSize.width / 100, length: referenceImage.physicalSize.width / 100, chamferRadius: 0.01) // x axis
        let planeNode1 = SCNNode(geometry: plane1)
        let mat1 = SCNMaterial()
        mat1.diffuse.contents = UIColor.red
        planeNode1.geometry?.materials = [mat1]
        
        let plane2 = SCNBox(width: referenceImage.physicalSize.width / 100, height: referenceImage.physicalSize.width / 100, length: referenceImage.physicalSize.width / 5, chamferRadius: 0.01) // z axis
        let planeNode2 = SCNNode(geometry: plane2)
        let mat2 = SCNMaterial()
        mat2.diffuse.contents = UIColor.blue
        planeNode2.geometry?.materials = [mat2]
        
        let plane3 = SCNBox(width: referenceImage.physicalSize.width / 100, height: referenceImage.physicalSize.width / 5, length: referenceImage.physicalSize.width / 100, chamferRadius: 0.01) // y axis
        let planeNode3 = SCNNode(geometry: plane3)
        let mat3 = SCNMaterial()
        mat3.diffuse.contents = UIColor.green
        planeNode3.geometry?.materials = [mat3]
        
        crosshairNodes.append(contentsOf: [planeNode1, planeNode2, planeNode3])
        
        return crosshairNodes
    }
}
