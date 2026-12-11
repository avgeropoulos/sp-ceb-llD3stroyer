import SwiftUI

struct LibraryView: View {
    var body: some View {
        NavigationStack {
            List {
                LibrarySections()
            }
            .scrollContentBackground(.hidden)
            .screenBackground()
            .navigationTitle("Library")
            .libraryDestinations()
        }
    }
}

/// The Library's list sections: in LibraryView and, in the nurse app, under Learn's tiles.
struct LibrarySections: View {
    var body: some View {
        Section {
            Text("Short findings from published research. Tap one to see the source.")
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .listRowBackground(Color.clear)
        } header: {
            Text("By the numbers")
        }
        ByTheNumbersSection()
        if AppInfo.isNurse {
            Section("The burnout map") {
                WhatHelpsLibraryRow()
                    .listRowBackground(Theme.card)
                NavigationLink {
                    NurseResearchView()
                } label: {
                    Text("What the research shows")
                        .font(.headline)
                }
                .listRowBackground(Theme.card)
            }
        }
        Section("Articles") {
            ForEach(ArticleLibrary.all) { article in
                NavigationLink(value: article.id) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(article.title)
                            .font(.headline)
                        Text(article.summary)
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryText)
                        Text("\(article.minutes) min read")
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Theme.card)
            }
        }
    }
}

extension View {
    /// Where the Library's rows lead: a source, or an article by its id.
    func libraryDestinations() -> some View {
        navigationDestination(for: EvidenceLink.self) { SourceDetailView(entryID: $0.id) }
            .navigationDestination(for: String.self) { id in
                if let article = ArticleLibrary.all.first(where: { $0.id == id }) {
                    ArticleView(article: article)
                }
            }
    }
}

struct ArticleView: View {
    let article: Article

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(article.title)
                    .font(.title.weight(.semibold))
                Text("By \(article.byline) · \(article.minutes) min read")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                ForEach(article.paragraphs, id: \.self) { paragraph in
                    Text(paragraph)
                        .lineSpacing(4)
                }
                Divider()
                Text(ArticleLibrary.disclaimer)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            .padding(20)
        }
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
    }
}
