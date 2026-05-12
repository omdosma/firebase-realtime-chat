//
//  SwiftUIView.swift
//  ChatWithD
//
//  Created by Omprakash on 06/05/26.
//

import SwiftUI

struct SwiftUIView: View {
    var body: some View {
        Text(/*@START_MENU_TOKEN@*/"Hello, World!"/*@END_MENU_TOKEN@*/)
        ForEach(0...10, id: \.self){ data in
           Text("Hlo this is Data \(data)")
        }
       Text("Hello Dosto its a testing")
            .frame(width: 100,height: 200,alignment: .bottom)
        Text("Text Chapter: This chapter explains how we will display text in the view. It also explains how we can customize the text according to the requirement of the design.").multilineTextAlignment(.center)
    }
}

#Preview {
    SwiftUIView()
}
