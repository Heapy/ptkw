import PhotosUI
import SwiftUI

struct PhotoModeView: View {
    @Bindable var viewModel: PhotoModeViewModel
    @State private var photosItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var didAutoPresentCamera = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                imageArea
                Divider()
                hint
            }
            .navigationTitle("Photo")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showCamera = true
                    } label: {
                        Label("Camera", systemImage: "camera")
                    }
                    .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))

                    PhotosPicker(selection: $photosItem, matching: .images) {
                        Label("Library", systemImage: "photo.on.rectangle")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack {
                    if !viewModel.selectedWordIDs.isEmpty {
                        Button(role: .cancel) {
                            viewModel.clearSelection()
                        } label: {
                            Label("Clear", systemImage: "xmark.circle")
                        }
                    }
                    Spacer()
                    Button {
                        viewModel.openDetailFromSelection()
                    } label: {
                        Label("Open", systemImage: "arrow.right.circle.fill")
                    }
                    .disabled(viewModel.selectedWordIDs.isEmpty)
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(.bar)
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker { img in
                    Task { await viewModel.setImage(img) }
                }
                .ignoresSafeArea()
            }
            .onChange(of: photosItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        await viewModel.setImage(img)
                    }
                    photosItem = nil
                }
            }
            .navigationDestination(item: $viewModel.pendingSession) { session in
                PhraseDetailView(session: session)
            }
            .onAppear {
                guard !didAutoPresentCamera,
                      viewModel.image == nil,
                      UIImagePickerController.isSourceTypeAvailable(.camera) else { return }
                didAutoPresentCamera = true
                showCamera = true
            }
        }
    }

    @ViewBuilder private var imageArea: some View {
        if let image = viewModel.image {
            ZStack {
                WordOverlayView(
                    image: image,
                    words: viewModel.words,
                    selectedIDs: viewModel.selectedWordIDs,
                    onToggle: { word in viewModel.toggleSelection(word) },
                    onSelectLine: { lineID in viewModel.selectLine(lineID) },
                    onDragSelect: { ids in viewModel.setSelection(ids) }
                )
                if viewModel.isAnalyzing {
                    ProgressView("Reading text…")
                        .padding()
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 280)
        } else {
            ContentUnavailableView(
                "No image",
                systemImage: "photo",
                description: Text("Use Camera or Library to capture Portuguese text.")
            )
            .frame(maxWidth: .infinity, minHeight: 280)
        }
    }

    @ViewBuilder private var hint: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !viewModel.words.isEmpty {
                if viewModel.selectedPhrase.isEmpty {
                    Text("Tap a word, drag across several, or long-press to grab a whole line.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    Text(viewModel.selectedPhrase)
                        .font(.body)
                        .textSelection(.enabled)
                }
            }
            if let message = viewModel.error {
                Text(message).foregroundStyle(.red).font(.footnote)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
