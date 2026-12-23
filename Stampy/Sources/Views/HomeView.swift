//
//  HomeView.swift
//  Stampy
//
//  Created by Ebtisam Khalid on 17/11/2025.
//
import SwiftUI

struct HomeView: View {
    @StateObject private var vm = StampViewModel()
    @EnvironmentObject var cartVM: CartViewModel
    @EnvironmentObject var authVM: AuthViewModel

    @State private var showUpload = false
    @State private var searchText = ""
    @State private var selectedCategory: String? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .center, spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Stampy")
                                    .font(.title.bold())
                                    .foregroundStyle(StampyTheme.ink)
                                Text("Postage, inks, and paper")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 8)
                            NavigationLink {
                                CartView()
                            } label: {
                                CartButton(cart: cartVM)
                            }
                            Button {
                                showUpload = true
                            } label: {
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 40, height: 40)
                                    .background(StampyTheme.ink)
                                    .clipShape(Circle())
                            }
                            .accessibilityLabel("Add a stamp")
                        }
                        SearchBar(searchText: $searchText)
                        ImageSlider()
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 8)

                    Section {
                        Text(selectedCategory ?? "Hot deals")
                            .font(.headline)
                            .fontWeight(.bold)
                            .padding(.leading, 20)
                            .padding(.bottom, 12)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        catalogBody
                    } header: {
                        ScrollableList(
                            categories: categories,
                            selectedCategory: $selectedCategory
                        )
                        .padding(.vertical, 8)
                        .background(StampyTheme.paper)
                    }
                }
            }
            .background(StampyTheme.paper)
            .navigationDestination(isPresented: $showUpload) {
                AddStampView(vm: vm)
            }
            .task {
                await vm.fetchStamps()
            }
        }
        .environmentObject(cartVM)
    }

    @ViewBuilder
    private var catalogBody: some View {
        if vm.isLoading && vm.stamps.isEmpty {
            VStack(spacing: 10) {
                ProgressView()
                Text("Loading the catalog")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 36)
        } else if let loadError = vm.loadError, vm.stamps.isEmpty {
            VStack(spacing: 12) {
                Text("The catalog didn't load")
                    .font(.headline)
                Text(loadError)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Try again") {
                    Task { await vm.fetchStamps() }
                }
                .buttonStyle(.borderedProminent)
                .tint(StampyTheme.ink)
            }
            .padding(24)
        } else if filteredStamps.isEmpty {
            Text(emptyResultsMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .padding(.horizontal)
        } else {
            StampsList(stamps: filteredStamps)
        }
    }

    var filteredStamps: [Stamp] {
        CatalogFilter.apply(
            stamps: vm.stamps,
            selectedCategory: selectedCategory,
            searchText: searchText
        )
    }

    private var emptyResultsMessage: String {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !q.isEmpty {
            return "No stamps match \"\(q)\""
        }
        return "No stamps in this category"
    }

    private var categories: [String] {
        CatalogFilter.categoryChips(from: vm.stamps)
    }
}

#Preview {
    HomeView()
        .environmentObject(AuthViewModel())
        .environmentObject(CartViewModel())
}
